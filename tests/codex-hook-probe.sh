#!/usr/bin/env bash
# Manual (fora do run.sh): prova a trava de leitura no binário real do Codex.
# Instala este pacote num CODEX_HOME temporário e usa provedor HTTP falso em
# loopback: sem login, sem inferência e sem tocar na configuração pessoal.
# Uso: bash tests/codex-hook-probe.sh --codex-bin <codex>
source "$(dirname "$0")/lib.sh"
command -v node >/dev/null 2>&1 || { echo 'codex-hook-probe: Node.js ausente' >&2; exit 3; }
if [ "${1:-}" != --codex-bin ] || [ ! -f "${2:-}" ]; then
  echo 'uso: codex-hook-probe.sh --codex-bin <codex>' >&2; exit 3
fi
bin="$2"; raiz="$ROOT"; tmp="$SP"
if command -v cygpath >/dev/null 2>&1; then
  bin="$(cygpath -m "$bin")"; raiz="$(cygpath -m "$ROOT")"; tmp="$(cygpath -ml "$SP")"
fi
node - "$bin" "$raiz" "$tmp" <<'NODE'
'use strict';
const fs = require('fs'), path = require('path'), http = require('http'), cp = require('child_process');
const [bin, raiz, tmp] = process.argv.slice(2);
const RECUSA = 'Command blocked by PreToolUse hook: leitura-guard:';
const casos = [
  { nome: 'com confiança', cmd: 'cat big.txt', confia: true, recusa: true },
  { nome: 'modo código', cmd: 'cat big.txt', confia: true, codigo: true, recusa: true },
  { nome: 'filtro passa', cmd: 'cat big.txt | Select-Object -First 5', confia: true, recusa: false },
  { nome: 'sem confiança', cmd: 'cat big.txt', confia: false, recusa: false },
];

function sse(res, id, item) {
  res.writeHead(200, { 'content-type': 'text/event-stream' });
  const usage = { input_tokens: 1, output_tokens: 1, total_tokens: 2 };
  for (const e of [
    { type: 'response.created', response: { id } },
    { type: 'response.output_item.done', output_index: 0, item },
    { type: 'response.completed', response: { id, usage } },
  ]) res.write(`event: ${e.type}\ndata: ${JSON.stringify(e)}\n\n`);
  res.end();
}
function chamada(caso) {
  if (caso.codigo) {
    const input = `const r = await tools.exec_command({cmd: ${JSON.stringify(caso.cmd)}}); text(JSON.stringify(r));`;
    return { type: 'custom_tool_call', id: 'f1', call_id: 'c1', name: 'exec', input };
  }
  return { type: 'function_call', id: 'f1', call_id: 'c1', name: 'exec_command', arguments: JSON.stringify({ cmd: caso.cmd }) };
}

async function roda(caso, n) {
  const base = path.join(tmp, `caso ${n}`), mk = path.join(base, 'mk'), pl = path.join(mk, 'plugins', 'audora-commander');
  const home = path.join(base, 'home'), work = path.join(base, 'work');
  for (const d of [path.join(mk, '.claude-plugin'), path.join(home, 'tmp'), work]) fs.mkdirSync(d, { recursive: true });
  for (const d of ['.codex-plugin', 'codex-skills', 'hooks', 'skills', 'templates']) fs.cpSync(path.join(raiz, d), path.join(pl, d), { recursive: true });
  fs.writeFileSync(path.join(mk, '.claude-plugin', 'marketplace.json'), JSON.stringify({
    name: 'sonda', owner: { name: 'sonda' }, plugins: [{ name: 'audora-commander', source: './plugins/audora-commander' }] }));
  fs.writeFileSync(path.join(work, 'MEMORY.md'), 'memory-schema: 1\n');
  fs.writeFileSync(path.join(work, 'big.txt'), 'FIXTURE\n'.repeat(300));
  const env = { HOME: home, USERPROFILE: home, CODEX_HOME: home, APPDATA: home, LOCALAPPDATA: home,
    TEMP: path.join(home, 'tmp'), TMP: path.join(home, 'tmp'), AUDORA_CHAVE_FALSA: 'falsa' };
  for (const k of ['SystemRoot', 'ComSpec', 'PATHEXT', 'PATH', 'ProgramFiles']) if (process.env[k]) env[k] = process.env[k];
  for (const a of [['marketplace', 'add', mk], ['add', 'audora-commander@sonda']]) {
    const r = cp.spawnSync(bin, ['plugin', ...a], { env, encoding: 'utf8', timeout: 60000, windowsHide: true });
    if (r.status !== 0) throw new Error(`plugin ${a[0]}: ${r.stderr || r.error}`);
  }
  let pedidos = 0, retorno = '';
  const srv = http.createServer((req, res) => {
    let corpo = '';
    req.on('data', (d) => { corpo += d; });
    req.on('end', () => {
      if (!/responses$/.test(req.url)) { res.writeHead(404); res.end(); return; }
      pedidos++;
      if (pedidos === 1) { sse(res, 'r1', chamada(caso)); return; }
      retorno = JSON.stringify(JSON.parse(corpo).input.filter((x) => /_output$/.test(x.type)).map((x) => x.output));
      sse(res, 'r2', { type: 'message', id: 'm1', role: 'assistant', content: [{ type: 'output_text', text: 'fim' }] });
    });
  });
  await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
  // Acesso total só porque o único comando executado é o fixo de `casos`, na fixture.
  const args = ['exec', '--json', '--skip-git-repo-check', '-s', 'danger-full-access', '-m', 'sonda', '-c', 'model_provider="sonda"', '-c',
    `model_providers.sonda={name="sonda",base_url="http://127.0.0.1:${srv.address().port}",env_key="AUDORA_CHAVE_FALSA",wire_api="responses",requires_openai_auth=false}`];
  if (caso.confia) args.push('--dangerously-bypass-hook-trust');
  if (caso.codigo) args.push('-c', 'features.code_mode=true');
  const filho = cp.spawn(bin, [...args, 'sonda'], { cwd: work, env, stdio: 'ignore', windowsHide: true });
  const relogio = setTimeout(() => filho.kill(), 60000);
  await new Promise((ok, erro) => { filho.on('close', ok); filho.on('error', erro); });
  clearTimeout(relogio); srv.closeAllConnections(); srv.close();
  const recusou = retorno.includes(RECUSA), leu = retorno.includes('FIXTURE');
  return recusou === caso.recusa && leu === !caso.recusa ? '' : `retorno inesperado: ${retorno.slice(0, 300) || '(vazio)'}`;
}

(async () => {
  let falhas = 0;
  const res = await Promise.all(casos.map((c, n) => roda(c, n).catch((e) => e.message)));
  res.forEach((erro, n) => {
    if (erro) falhas++;
    console.log(`${erro ? 'FAIL' : 'ok'}: ${casos[n].nome}${erro ? ` — ${erro}` : ''}`);
  });
  // O Windows demora a soltar o CODEX_HOME; o trap do lib.sh não tenta de novo.
  casos.forEach((_, n) => fs.rmSync(path.join(tmp, `caso ${n}`), { recursive: true, force: true, maxRetries: 20, retryDelay: 250 }));
  console.log(`codex-hook-probe: PASS=${casos.length - falhas} FAIL=${falhas}`);
  process.exitCode = falhas ? 1 : 0;
})();
NODE
