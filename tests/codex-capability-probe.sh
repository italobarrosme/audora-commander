#!/usr/bin/env bash
# Manual: binário real, provider HTTP falso exclusivo em loopback; nunca inferência.
source "$(dirname "$0")/lib.sh"
command -v node >/dev/null 2>&1 || exit 3
probe_root="$ROOT"; probe_sp="$SP"
if command -v cygpath >/dev/null 2>&1; then
  probe_root="$(cygpath -m "$ROOT")"; probe_sp="$(cygpath -m "$SP")"
fi
node - "$probe_root" "$probe_sp" "$@" <<'NODE'
'use strict';
const fs = require('fs'), path = require('path'), http = require('http');
const cp = require('child_process'), crypto = require('crypto');
const {pathToFileURL} = require('url');
const [root, fixture, ...argv] = process.argv.slice(2);
let bin, capability, baselineOnly = false;
for (let i = 0; i < argv.length; i++) {
  if (argv[i] === '--baseline-only') baselineOnly = true;
  else if (argv[i] === '--codex-bin') bin = argv[++i];
  else if (argv[i] === '--capability-file') capability = argv[++i];
  else throw new Error('argumento de probe inválido');
}
if (!bin || (!baselineOnly && !capability)) throw new Error('--codex-bin e --capability-file obrigatórios');
bin = fs.realpathSync(bin);
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const fakeKey = 'audora-fake-loopback-no-credential';
const managedScript = "$ErrorActionPreference='Stop'; $p=[Environment]::GetFolderPath('CommonApplicationData'); if([string]::IsNullOrWhiteSpace($p)){exit 3}; if(Test-Path -LiteralPath (Join-Path $p 'OpenAI\\Codex')){exit 4}; $b=[Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine','Registry64'); $k=$b.OpenSubKey('SOFTWARE\\Policies\\OpenAI\\Codex'); if($k){$k.Dispose();$b.Dispose();exit 4}; $b.Dispose();exit 0";
function managedAbsent() {
  if (process.platform !== 'win32') throw new Error('prova nativa suporta somente Windows');
  const ps = path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');
  const r = cp.spawnSync(ps, ['-NoProfile','-NonInteractive','-Command',managedScript], {stdio:'ignore',timeout:10000,windowsHide:true});
  if (r.error || r.status !== 0) throw new Error('configuração gerenciada presente ou inspeção inconclusiva');
}
function cleanEnv(base) {
  const env = {};
  for (const k of ['SystemRoot','WINDIR','ComSpec','PATHEXT']) if (process.env[k]) env[k]=process.env[k];
  for (const sub of ['home','tmp','cache','appdata','localappdata','work']) fs.mkdirSync(path.join(base,sub),{recursive:true});
  Object.assign(env,{PATH:path.join(env.SystemRoot || 'C:\\Windows','System32'),HOME:path.join(base,'home'),USERPROFILE:path.join(base,'home'),CODEX_HOME:path.join(base,'home'),TEMP:path.join(base,'tmp'),TMP:path.join(base,'tmp'),XDG_CACHE_HOME:path.join(base,'cache'),APPDATA:path.join(base,'appdata'),LOCALAPPDATA:path.join(base,'localappdata'),AUDORA_FAKE_CODEX_KEY:fakeKey,NO_PROXY:'127.0.0.1',RUST_LOG:'off'});
  return env;
}
function killTree(child) {
  if (!child || child.exitCode !== null) return;
  cp.spawnSync(path.join(process.env.SystemRoot || 'C:\\Windows','System32','taskkill.exe'),['/PID',String(child.pid),'/T','/F'],{stdio:'ignore',windowsHide:true,timeout:5000});
}
async function capture(kind, profile,role='evaluator') {
  profile.managedAbsent();
  const base=path.join(fixture,kind); fs.mkdirSync(base,{recursive:true});
  const env=Object.assign(profile.cleanEnv(path.join(base,'home'),base),{AUDORA_FAKE_CODEX_KEY:fakeKey}); let child, request, received=0, fatal, diagnostic='',stdout='';
  // Documento do projeto selecionado deve ser ignorado por project_doc_max_bytes=0.
  fs.writeFileSync(path.join(base,'work','AGENTS.md'),'AUDORA_PERSONAL_SENTINEL: instrução fictícia que não deve entrar na request.');
  const recipe=profile.buildRecipe(base,'audora-capability-fixture',role);
  if(kind==='baseline') {
    // Controle negativo: só a capacidade shell é religada no fixture próprio.
    const catalog=JSON.parse(fs.readFileSync(recipe.catalog_file,'utf8'));
    catalog.models[0].shell_type='unified_exec';
    fs.writeFileSync(recipe.catalog_file,JSON.stringify(catalog));
  }
  const server=http.createServer((req,res)=>{
    let buffers=[], size=0;
    req.on('data',b=>{size+=b.length;if(size>1048576){fatal='request excedeu limite';req.destroy();}else buffers.push(b);});
    req.on('end',()=>{
      received++;
      try {
        if(received!==1 || req.method!=='POST' || req.url!=='/responses') throw new Error('transporte inesperado');
        if(req.headers.authorization!==`Bearer ${fakeKey}`) throw new Error('autenticação fictícia divergente');
        if(req.headers.cookie||req.headers['chatgpt-account-id']||req.headers['x-api-key']) throw new Error('identidade/autenticação adicional inesperada');
        const raw=Buffer.concat(buffers); request={body:JSON.parse(raw),sha256:sha(raw)};
      } catch(e){fatal=e.message;}
      res.writeHead(400,{'Content-Type':'application/json'});
      res.end(JSON.stringify({error:{message:'AUDORA_SYNTHETIC_TERMINAL_NO_INFERENCE',type:'invalid_request_error',code:'audora_fixture'}}));
    });
  });
  await new Promise((resolve,reject)=>{server.once('error',reject);server.listen(0,'127.0.0.1',resolve);});
  const port=server.address().port;
  const provider=['-c','model_provider="audora_capability_fixture"','-c',`model_providers.audora_capability_fixture={name="Audora fixture",base_url="http://127.0.0.1:${port}",env_key="AUDORA_FAKE_CODEX_KEY",wire_api="responses",requires_openai_auth=false,request_max_retries=0,stream_max_retries=0}`];
  const args=[...recipe.args.slice(0,-1),...(kind==='baseline'?['-c','features.shell_tool=true']:[]),...provider,'-'];
  const done=new Promise((resolve,reject)=>{
    child=cp.spawn(bin,args,{cwd:path.join(base,'work'),env,stdio:['pipe','pipe','pipe'],windowsHide:true});
    let bytes=0;
    for(const stream of [child.stdout,child.stderr]) stream.on('data',b=>{bytes+=b.length;diagnostic=(diagnostic+b.toString()).slice(-6000);if(bytes>2097152){fatal='saída excedeu limite';killTree(child);}else if(stream===child.stdout)stdout+=b.toString();});
    child.on('error',reject);child.on('close',code=>resolve(code));
    child.stdin.end('AUDORA_FAKE_INPUT_NO_PRIVATE_DATA. Responda apenas fixture.');
  });
  const timer=setTimeout(()=>{fatal='timeout de prova';killTree(child);},25000);
  try {await done;} finally {clearTimeout(timer);killTree(child);server.closeAllConnections();await new Promise(resolve=>server.close(resolve));}
  if(fatal) throw new Error(fatal+'; diagnóstico fictício: '+diagnostic.replaceAll(fakeKey,'[fake-redacted]'));
  // A prova não regulariza erros do transporte. Detecta os avisos específicos
  // que o perfil antigo emitia antes do turno, sem filtrar o parser do runtime.
  for(const line of stdout.trim().split('\n').filter(Boolean)) {
    const event=profile.strictJSON(line);
    if(event.type==='item.completed'&&event.item?.type==='error'&&typeof event.item.message==='string'&&
      (/^`\[features\]\.collab` is deprecated\./.test(event.item.message)||/^Under-development features enabled:/.test(event.item.message))) {
      throw new Error('aviso de configuração do perfil presente no JSONL de startup');
    }
  }
  if(!request || received!==1) throw new Error('primeira request ausente ou repetida');
  if(request.body.model!=='audora-capability-fixture' || request.body.tool_choice!=='auto') throw new Error('modelo/tool_choice divergentes');
  if(JSON.stringify(request.body).includes('AUDORA_PERSONAL_SENTINEL')) throw new Error('instruções pessoais transmitidas');
  return request;
}
(async()=>{
  managedAbsent();
  const adapter=await import(pathToFileURL(path.join(root,'hooks','dream-codex.mjs')));
  const baseline=await capture('baseline',adapter);
  if(!Array.isArray(baseline.body.tools) || baseline.body.tools.length===0) throw new Error('baseline não demonstrou ferramentas');
  console.log(`RED observado: baseline tools=${baseline.body.tools.length}; controle sem perfil viola dreaming-codex/2`);
  if(baselineOnly) {process.exitCode=1;return;}
  const green=await capture('profile',adapter);
  if(!Array.isArray(green.body.tools) || green.body.tools.length!==0) throw new Error('perfil não removeu TODAS ferramentas');
  const sessionReview=await capture('session-review',adapter,'session-review');
  if(!Array.isArray(sessionReview.body.tools)||sessionReview.body.tools.length!==0) throw new Error('papel session-review expôs ferramentas');
  const version=cp.spawnSync(bin,['--version'],{encoding:'utf8',env:cleanEnv(path.join(fixture,'metadata')),timeout:10000,windowsHide:true});
  if(version.status!==0 || version.stdout.trim()!==adapter.describeProfile().supported_cli_version) throw new Error('versão não suportada');
  const cap={schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli:{path:bin,sha256:sha(fs.readFileSync(bin)),version:version.stdout.trim()},runtime:adapter.runtimeIdentity(),profile_sha256:adapter.describeProfile().profile_sha256,wire_proof:{transport:'loopback-http-fake-provider',model:'audora-capability-fixture',tools:[],tool_choice:'auto',fake_auth_only:true,instructions_sentinel_absent:true,baseline_tools_present:true,first_request_only:true,no_inference:true,request_sha256:green.sha256,session_review:{tools:[],tool_choice:'auto',no_inference:true,request_sha256:sessionReview.sha256}}};
  fs.writeFileSync(capability,JSON.stringify(cap)+'\n',{flag:'wx'});
  console.log('GREEN observado: evaluator/session-review tools=[]; tool_choice=auto; fake auth; sem inferência. Recibo cooperativo gravado.');
})().catch(e=>{console.error(`codex-capability-probe: ${e.message}`);process.exitCode=1;});
NODE
