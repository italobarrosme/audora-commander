#!/usr/bin/env bash
# dreaming-codex/2,/3 — protocolo sintético; nunca usa CLI, auth ou logs pessoais.
source "$(dirname "$0")/lib.sh"
ADAPTER="$ROOT/hooks/dream-codex"
assert_file "$ADAPTER" 'dreaming-codex/3 parser Codex existe'
if [ ! -f "$ADAPTER" ]; then report; exit 1; fi

model='audora-model-fixture'
raw="$SP/resposta.jsonl"
jqkey() { perl -MJSON::PP -0777 -e 'binmode STDOUT,":encoding(UTF-8)";my $d=decode_json(join "",<STDIN>);for(@ARGV){$d=ref($d) eq "ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
parse() { out="$(bash "$ADAPTER" --parse-only "$raw" --model "$model" 2>"$SP/erro")"; code=$?; }
fixture() {
  perl -MJSON::PP -e '
    my($file,$kind)=@ARGV;my $j=JSON::PP->new->canonical->utf8;
    my @r=({type=>"thread.started",thread_id=>"thread-fixture"},{type=>"turn.started"});
    splice @r,1,0,{type=>"item.completed",item=>{id=>"startup-error-1",type=>"error",message=>"Synthetic startup warning"}} if $kind eq "startup-error";
    push @r,{type=>"item.completed",item=>{id=>"reason-1",type=>"reasoning",text=>"Resumo sintético"}};
    my $text=$kind eq "text"?"Resposta de transporte sem JSON":q({"decision":"keep"});
    push @r,{type=>"item.completed",item=>{id=>"message-1",type=>"agent_message",text=>$text}};
    my $usage={input_tokens=>12,cached_input_tokens=>2,cache_write_input_tokens=>0,output_tokens=>3,reasoning_output_tokens=>1};
    $usage={map {$_=>0} keys %$usage} if $kind eq "zero";
    $usage->{input_tokens}=-1 if $kind eq "negative-usage";
    $usage->{output_tokens}="not-a-number" if $kind eq "string-usage";
    my $terminal={type=>"turn.completed",usage=>$usage};delete $terminal->{usage} if $kind eq "missing-usage";
    if($kind eq "ambiguous"){push @r,{type=>"item.completed",item=>{id=>"message-2",type=>"agent_message",text=>q({"decision":"drop"})}}}
    if($kind =~ /^tool:(.+)$/){push @r,{type=>"item.started",item=>{id=>"tool-1",type=>$1,command=>"DO-NOT-EXECUTE",status=>"in_progress"}}}
    if($kind eq "unknown-item"){push @r,{type=>"item.completed",item=>{id=>"new-1",type=>"future_item",text=>"fixture"}}}
    if($kind eq "unknown-event"){push @r,{type=>"future.event",data=>"fixture"}}
    if($kind eq "error"){push @r,{type=>"error",message=>"erro sintético"}}
    if($kind eq "failed"){push @r,{type=>"turn.failed",error=>{message=>"falha sintética"}}}
    push @r,$terminal unless $kind eq "truncated";
    push @r,$terminal if $kind eq "duplicate-terminal";
    @r=($terminal) if $kind eq "missing-start";
    push @r,{type=>"item.completed",item=>{id=>"late-1",type=>"agent_message",text=>"late"}} if $kind eq "after-terminal";
    open my $f,">:raw",$file or die $!;print $f $j->encode($_),"\n" for @r;
    print $f q({"type":) if $kind eq "broken-tail";
    print $f "{invalid}\n" if $kind eq "malformed";
    close $f;
  ' "$raw" "$1"
}
rejected() {
  fixture "$1"; parse
  if [ "$code" -ne 0 ]; then ok; else ko "dreaming-codex/3 $2"; fi
}

fixture valid
before="$(sha256sum < "$raw")"
parse
assert_eq 0 "$code" 'dreaming-codex/3 JSONL completo aceito sem CLI/home/CAP'
if [ "$code" -eq 0 ]; then
  assert_eq 2 "$(jqkey schema_version <<< "$out")" 'dreaming-codex/3 schema próprio v2'
  assert_eq codex "$(jqkey provider <<< "$out")" 'dreaming-codex/3 provedor próprio'
  assert_eq complete "$(jqkey status <<< "$out")" 'dreaming-codex/3 estado completo'
  assert_eq '{"decision":"keep"}' "$(jqkey response_text <<< "$out")" 'dreaming-codex/3 texto final preservado'
  assert_eq "$model" "$(jqkey model requested <<< "$out")" 'dreaming-codex/3 modelo solicitado preservado'
  assert_eq null "$(jqkey model resolved <<< "$out")" 'dreaming-codex/3 modelo efetivo não inventado'
  assert_eq operator-supplied-unverified "$(jqkey model identity <<< "$out")" 'dreaming-codex/3 identidade não verificada explícita'
  assert_eq null "$(jqkey cost_usd <<< "$out")" 'dreaming-codex/3 custo não inventado'
  assert_eq 0 "$(jqkey tool_calls_observed <<< "$out")" 'dreaming-codex/3 nenhuma ferramenta no transporte'
  assert_eq 12 "$(jqkey usage reported input_tokens <<< "$out")" 'dreaming-codex/3 uso reportado preservado'
  assert_eq cli-reported-may-default-zero "$(jqkey usage source <<< "$out")" 'dreaming-codex/3 origem do contador declarada'
  assert_eq "${before%% *}" "$(jqkey raw_sha256 <<< "$out")" 'dreaming-codex/3 hash dos bytes brutos'
  assert_not_contains "$out" modelUsage 'dreaming-codex/3 não fabrica metadata Claude'
  assert_not_contains "$out" total_cost_usd 'dreaming-codex/3 não fabrica preço Claude'
fi
assert_eq "$before" "$(sha256sum < "$raw")" 'dreaming-codex/3 parser não modifica evidência'

fixture text; parse
assert_eq 0 "$code" 'dreaming-codex/3 texto não JSON é transporte válido'
if [ "$code" -eq 0 ]; then assert_eq 'Resposta de transporte sem JSON' "$(jqkey response_text <<< "$out")" 'dreaming-codex/3 grader recebe texto sem JSON'; fi
fixture missing-usage; parse
assert_eq 0 "$code" 'dreaming-codex/3 uso ausente não invalida transporte'
if [ "$code" -eq 0 ]; then
  assert_eq null "$(jqkey usage reported <<< "$out")" 'dreaming-codex/3 uso ausente é null'
  assert_eq unknown "$(jqkey usage source <<< "$out")" 'dreaming-codex/3 origem ausente é unknown'
fi
fixture zero; parse
assert_eq 0 "$code" 'dreaming-codex/3 zeros do CLI não invalidam transporte'
if [ "$code" -eq 0 ]; then assert_eq unknown-or-default-zero "$(jqkey usage source <<< "$out")" 'dreaming-codex/3 zero não prova ausência de uso'; fi

for kind in command_execution file_change mcp_tool_call collab_tool_call web_search todo_list; do
  rejected "tool:$kind" "recusa evento de ferramenta $kind"
done
rejected unknown-item 'recusa item não reconhecido'
rejected unknown-event 'recusa evento não reconhecido'
rejected error 'recusa erro mesmo após texto final'
fixture startup-error
before="$(sha256sum < "$raw")"
parse
assert_eq 2 "$code" 'perfil-codex-sem-avisos/2 erro antes do turno recusa transporte com final válido'
assert_eq invalid-output "$(jqkey error code <<< "$out")" 'perfil-codex-sem-avisos/2 erro de startup permanece invalid-output'
assert_not_contains "$out" response_text 'perfil-codex-sem-avisos/2 não normaliza resposta após erro de startup'
assert_eq "$before" "$(sha256sum < "$raw")" 'perfil-codex-sem-avisos/2 preserva JSONL com erro de startup'
rejected failed 'recusa turn.failed'
rejected truncated 'recusa fluxo sem terminal'
rejected broken-tail 'recusa cauda truncada'
rejected malformed 'recusa JSONL malformado'
rejected ambiguous 'recusa várias mensagens finais'
rejected duplicate-terminal 'recusa terminais duplicados'
rejected missing-start 'recusa terminal sem início'
rejected after-terminal 'recusa mensagens posteriores ao terminal'
rejected negative-usage 'recusa contadores negativos'
rejected string-usage 'recusa contadores não numéricos'
printf '\377\n' > "$raw"; parse
if [ "$code" -ne 0 ]; then ok; else ko 'dreaming-codex/3 recusa UTF-8 inválido'; fi

fixture valid
out="$(bash "$ADAPTER" --parse-only "$raw" --model "$model" --model outro 2>"$SP/erro")"; code=$?
if [ "$code" -ne 0 ]; then ok; else ko 'dreaming-codex/3 argumentos duplicados recusados'; fi
out="$(bash "$ADAPTER" --parse-only "$SP/ausente.jsonl" --model "$model" 2>"$SP/erro")"; code=$?
if [ "$code" -ne 0 ]; then ok; else ko 'dreaming-codex/3 arquivo ausente recusado'; fi
fixture valid
perl -0777 -i -pe 's/"type":"thread.started"/"type":"unexpected","type":"thread.started"/' "$raw"
parse
if [ "$code" -ne 0 ]; then ok; else ko 'dreaming-codex/3 recusa chave type duplicada em JSON'; fi
fixture valid
perl -0777 -i -pe 's/"type":"thread.started"/"\\u0074ype":"unexpected","type":"thread.started"/' "$raw"
parse
if [ "$code" -ne 0 ]; then ok; else ko 'dreaming-codex/3 recusa chave equivalente por escape JSON'; fi
fixture valid
perl -0777 -i -pe 's/"input_tokens":12/"input_tokens":999,"input_tokens":12/' "$raw"
parse
if [ "$code" -ne 0 ]; then ok; else ko 'dreaming-codex/3 recusa chave de usage duplicada em JSON'; fi

# A plataforma comprovada pelo perfil é Windows. Nos demais ambientes, o parser
# continua exercitado acima; o probe deve declarar essa limitação antes do CLI.
if [ "$(node -p 'process.platform')" != win32 ]; then
  out="$(bash "$ADAPTER" --probe --codex-bin "$SP/ausente" --codex-home "$SP" --capability-file "$SP/ausente" --model "$model" 2>"$SP/erro")"; code=$?
  assert_eq 3 "$code" 'dreaming-codex/2 plataforma sem prova recusa probe'
  report; exit "$?"
fi

nativepath() { cygpath -w "$1"; }
fake="$SP/codex falso.js"; cap="$SP/capacidade.json"; cap_selected="$cap"
runtime_home="$SP/home explícito"; home_selected="$runtime_home"
request="$SP/request.json"; request_selected="$request"; output_selected="$SP/runtime.jsonl"
mkdir -p "$runtime_home" "$SP/link-target"
printf '%s\n' '{"task":"fixture task","retrieved_memory":[]}' > "$request"
printf '%s\n' 'AUTH-OPAQUE-FIXTURE-DO-NOT-READ' > "$runtime_home/auth.json"
fixture valid; cp "$raw" "$fake.jsonl"
cat > "$fake" <<'NODE'
#!/usr/bin/env node
const fs=require('node:fs');
const stem=process.argv[1],args=process.argv.slice(2);
if(args.length===1&&args[0]==='--version') {
  fs.appendFileSync(stem+'.metadata','version\n');
  process.stdout.write(fs.existsSync(stem+'.version')?fs.readFileSync(stem+'.version','utf8'):'codex-cli 0.169.0-alpha.11.1\n');
} else {
  fs.appendFileSync(stem+'.calls','dispatch\n');
  let input='';process.stdin.setEncoding('utf8');process.stdin.on('data',b=>input+=b);
  process.stdin.on('end',()=>{
    const config={};for(let i=0;i<args.length;i++) if(args[i]==='-c') {const s=args[i+1],k=s.indexOf('=');config[s.slice(0,k)]=s.slice(k+1);}
    const schema=args[args.indexOf('--output-schema')+1];
    fs.writeFileSync(stem+'.capture',JSON.stringify({args,input,environment:process.env,config,catalog:JSON.parse(fs.readFileSync(JSON.parse(config.model_catalog_json),'utf8')),schema:JSON.parse(fs.readFileSync(schema,'utf8'))}));
    const mode=fs.existsSync(stem+'.mode')?fs.readFileSync(stem+'.mode','utf8').trim():'valid';
    if(mode==='timeout') setInterval(()=>{},1000);
    else if(mode==='malformed') process.stdout.write('{invalid}\n');
    else if(mode==='large') process.stdout.write(Buffer.alloc(2097153,120));
    else process.stdout.write(fs.readFileSync(stem+'.jsonl'));
  });
}
NODE
cp "$fake" "$fake.original"
cat > "$SP/cap.mjs" <<'NODE'
import fs from 'node:fs';import crypto from 'node:crypto';import {pathToFileURL} from 'node:url';
const [adapter,file,dest]=process.argv.slice(2),{runtimeIdentity,describeProfile}=await import(pathToFileURL(adapter));
const runtime=runtimeIdentity(),cli={path:fs.realpathSync(file),sha256:crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex'),version:'codex-cli 0.169.0-alpha.11.1',interpreter:runtime};
fs.writeFileSync(dest,JSON.stringify({schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli,runtime,profile_sha256:describeProfile().profile_sha256,wire_proof:{transport:'loopback-http-fake-provider',model:'audora-capability-fixture',tools:[],tool_choice:'auto',fake_auth_only:true,instructions_sentinel_absent:true,baseline_tools_present:true,first_request_only:true,no_inference:true,request_sha256:'a'.repeat(64)}})+'\n');
NODE
cat > "$SP/mutate-cap.mjs" <<'NODE'
import fs from 'node:fs';const [source,dest,field]=process.argv.slice(2),cap=JSON.parse(fs.readFileSync(source,'utf8'));
if(field==='version')cap.cli.version='codex-cli 0.0.0';
if(field==='cli-hash')cap.cli.sha256='b'.repeat(64);
if(field==='profile-hash')cap.profile_sha256='b'.repeat(64);
if(field==='runtime-hash')cap.runtime.node_sha256='b'.repeat(64);
if(field==='tools')cap.wire_proof.tools=['exec_command'];
if(field==='auth')cap.wire_proof.fake_auth_only=false;
fs.writeFileSync(dest,JSON.stringify(cap)+'\n');
NODE
node "$SP/cap.mjs" "$(nativepath "$ROOT/hooks/dream-codex.mjs")" "$(nativepath "$fake")" "$(nativepath "$cap")"
probe() { out="$(bash "$ADAPTER" --probe --codex-bin "$fake" --codex-home "$home_selected" --capability-file "$cap_selected" --model "$model" 2>"$SP/erro")"; code=$?; }
dispatch() { local dispatch_timeout_seconds="${1:-15}"; out="$(env ANTHROPIC_API_KEY=AUDORA-PARENT-ANTHROPIC OPENAI_API_KEY=AUDORA-PARENT-OPENAI CODEX_HOME=AUDORA-PARENT-CODEX-HOME CODEX_CUSTOM_ID=AUDORA-PARENT-CODEX-ID CHATGPT_ACCOUNT_ID=AUDORA-PARENT-ACCOUNT bash "$ADAPTER" --codex-bin "$fake" --codex-home "$home_selected" --capability-file "$cap_selected" --model "$model" --request "$request_selected" --raw-output "$output_selected" --timeout-seconds "$dispatch_timeout_seconds" --role evaluator 2>"$SP/erro")"; code=$?; }
dispatch_count() { if [ -f "$fake.calls" ]; then wc -l < "$fake.calls" | tr -d ' '; else printf '0'; fi; }
refused_probe() { probe;if [ "$code" -ne 0 ];then ok;else ko "dreaming-codex/2 $1";fi;assert_no_file "$fake.calls" 'dreaming-codex/2 recusa antes de dispatch'; }

probe
assert_eq 0 "$code" 'dreaming-codex/2 recibo compatível aceito sem inferência'
if [ "$code" -eq 0 ]; then
  assert_eq supported "$(jqkey status <<< "$out")" 'dreaming-codex/2 probe supported'
  assert_eq 1.0.0 "$(jqkey adapter_version <<< "$out")" 'dreaming-codex/2 adapter versionado'
  cap_hash="$(sha256sum < "$cap")"
  assert_eq "${cap_hash%% *}" "$(jqkey capability_sha256 <<< "$out")" 'dreaming-codex/2 probe vincula bytes do recibo'
fi
assert_no_file "$fake.calls" 'dreaming-codex/2 probe não dispara request'
assert_not_contains "$out" AUTH-OPAQUE-FIXTURE-DO-NOT-READ 'dreaming-codex/2 auth opaca não aparece no probe'
# compatibilidade-login-codex/1,/2 — somente fixtures locais, antes do dispatch.
# Junctions seguem a convenção dos controles de links abaixo; não requerem
# privilégio de criação de symlink de arquivo no Windows.
for marker in auth.lock auth.json.lock; do
  marker_path="$runtime_home/$marker"
  printf '' > "$marker_path"
  marker_hash="$(sha256sum < "$marker_path")"
  probe
  assert_eq 0 "$code" "compatibilidade-login-codex/1 aceita $marker regular vazio"
  assert_eq 0 "$(dispatch_count)" 'compatibilidade-login-codex/1 probe de marker não dispara request'
  assert_empty "$(cat "$SP/erro")" 'compatibilidade-login-codex/1 probe não produz stderr'
  assert_file "$marker_path" 'compatibilidade-login-codex/1 preserva arquivo marker'
  assert_eq 0 "$(wc -c < "$marker_path" | tr -d ' ')" 'compatibilidade-login-codex/1 preserva tamanho zero'
  assert_eq "$marker_hash" "$(sha256sum < "$marker_path")" 'compatibilidade-login-codex/1 preserva hash dos bytes'
  printf '%s\n' 'MARKER-CONTENT-CANARY' > "$marker_path"
  marker_hash="$(sha256sum < "$marker_path")"
  probe
  assert_eq 3 "$code" "compatibilidade-login-codex/2 recusa $marker com conteúdo"
  assert_eq 0 "$(dispatch_count)" 'compatibilidade-login-codex/2 conteúdo recusado sem dispatch'
  assert_file "$marker_path" 'compatibilidade-login-codex/2 preserva marker recusado'
  assert_eq "$marker_hash" "$(sha256sum < "$marker_path")" 'compatibilidade-login-codex/2 preserva conteúdo recusado'
  rm "$marker_path"
  mkdir "$marker_path"
  probe
  assert_eq 3 "$code" "compatibilidade-login-codex/2 recusa diretório $marker"
  assert_eq 0 "$(dispatch_count)" 'compatibilidade-login-codex/2 diretório recusado sem dispatch'
  if [ -d "$marker_path" ] && [ ! -L "$marker_path" ]; then ok; else ko 'compatibilidade-login-codex/2 preserva diretório marker'; fi
  rmdir "$marker_path"
  node -e 'require("node:fs").symlinkSync(process.argv[1],process.argv[2],"junction")' "$(nativepath "$SP/link-target")" "$(nativepath "$marker_path")"
  probe
  assert_eq 3 "$code" "compatibilidade-login-codex/2 recusa link $marker"
  assert_eq 0 "$(dispatch_count)" 'compatibilidade-login-codex/2 link recusado sem dispatch'
  assert_eq true "$(node -e 'process.stdout.write(String(require("node:fs").lstatSync(process.argv[1]).isSymbolicLink()))' "$(nativepath "$marker_path")")" 'compatibilidade-login-codex/2 preserva link marker'
  node -e 'require("node:fs").unlinkSync(process.argv[1])' "$(nativepath "$marker_path")"
done
printf '' > "$runtime_home/auth.lock"
printf '' > "$runtime_home/auth.json.lock"
marker_pair_hash="$(sha256sum < "$runtime_home/auth.lock")$(sha256sum < "$runtime_home/auth.json.lock")"
probe
assert_eq 0 "$code" 'compatibilidade-login-codex/1 aceita os dois markers vazios juntos'
assert_eq 0 "$(dispatch_count)" 'compatibilidade-login-codex/1 coexistência sem dispatch'
assert_eq "$marker_pair_hash" "$(sha256sum < "$runtime_home/auth.lock")$(sha256sum < "$runtime_home/auth.json.lock")" 'compatibilidade-login-codex/1 preserva bytes dos dois markers'
assert_file "$runtime_home/auth.lock" 'compatibilidade-login-codex/1 preserva auth.lock coexistente'
assert_file "$runtime_home/auth.json.lock" 'compatibilidade-login-codex/1 preserva auth.json.lock coexistente'
assert_eq 00 "$(wc -c < "$runtime_home/auth.lock" | tr -d ' ')$(wc -c < "$runtime_home/auth.json.lock" | tr -d ' ')" 'compatibilidade-login-codex/1 preserva ambos tamanhos zero'
rm "$runtime_home/auth.lock" "$runtime_home/auth.json.lock"
# runtime-home-codex/1,/2 — conjunto finito de nomes e tipos nativos fictícios.
# O inventário abaixo lê somente arquivos sintéticos criados neste bloco, nunca
# auth.json ou qualquer banco/home real; hashes comprovam a preservação da fixture.
runtime_databases=()
for base in goals_1.sqlite logs_2.sqlite memories_1.sqlite queue_1.sqlite; do
  for suffix in '' -shm -wal; do runtime_databases+=("$base$suffix"); done
done
runtime_entries=(.sandbox installation_id "${runtime_databases[@]}")
runtime_state() {
  node -e 'const fs=require("node:fs"),p=require("node:path"),c=require("node:crypto"),home=process.argv[1];process.stdout.write(JSON.stringify(process.argv.slice(2).map(name=>{const file=p.join(home,name),st=fs.lstatSync(file);return {name,type:st.isSymbolicLink()?"link":st.isDirectory()?"directory":st.isFile()?"file":"other",size:st.isFile()?st.size:null,sha256:st.isFile()?c.createHash("sha256").update(fs.readFileSync(file)).digest("hex"):null,target:st.isSymbolicLink()?fs.readlinkSync(file):null};})));' "$(nativepath "$runtime_home")" "$@"
}
runtime_refused() {
  local label="$1"; shift
  local state_before="$(runtime_state "$@")"
  probe
  assert_eq 3 "$code" "runtime-home-codex/2 $label"
  assert_eq 0 "$(dispatch_count)" 'runtime-home-codex/2 recusa antes de dispatch'
  assert_eq "$state_before" "$(runtime_state "$@")" 'runtime-home-codex/2 preserva bytes e estrutura da fixture recusada'
}
mkdir "$runtime_home/.sandbox"
printf '%036d' 0 > "$runtime_home/installation_id"
for name in "${runtime_databases[@]}"; do printf '' > "$runtime_home/$name"; done
state_before="$(runtime_state "${runtime_entries[@]}")"
probe
assert_eq 0 "$code" 'runtime-home-codex/1 aceita os 14 nomes exatos com bancos vazios'
assert_eq 0 "$(dispatch_count)" 'runtime-home-codex/1 bootstrap não dispara request'
assert_eq "$state_before" "$(runtime_state "${runtime_entries[@]}")" 'runtime-home-codex/1 preserva os 14 artefatos vazios e installation_id'
assert_empty "$(cat "$SP/erro")" 'runtime-home-codex/1 probe de runtime não produz stderr'
for name in "${runtime_databases[@]}"; do printf '%s' "RUNTIME-FIXTURE-$name" > "$runtime_home/$name"; done
state_before="$(runtime_state "${runtime_entries[@]}")"
probe
assert_eq 0 "$code" 'runtime-home-codex/1 aceita os 12 bancos regulares com conteúdo fictício'
assert_eq 0 "$(dispatch_count)" 'runtime-home-codex/1 runtime coexistente não dispara request'
assert_eq "$state_before" "$(runtime_state "${runtime_entries[@]}")" 'runtime-home-codex/1 preserva conteúdo e estrutura dos 14 artefatos'
rmdir "$runtime_home/.sandbox"
printf '' > "$runtime_home/.sandbox"
runtime_refused '.sandbox deve ser diretório, não arquivo' "${runtime_entries[@]}"
rm "$runtime_home/.sandbox"
mkdir "$runtime_home/.sandbox"
for size in 0 35 37; do
  node -e 'require("node:fs").writeFileSync(process.argv[1],Buffer.alloc(Number(process.argv[2]),73))' "$(nativepath "$runtime_home/installation_id")" "$size"
  runtime_refused "installation_id com tamanho $size" "${runtime_entries[@]}"
done
rm "$runtime_home/installation_id"
mkdir "$runtime_home/installation_id"
runtime_refused 'installation_id deve ser arquivo, não diretório' "${runtime_entries[@]}"
rmdir "$runtime_home/installation_id"
printf '%036d' 0 > "$runtime_home/installation_id"
for name in "${runtime_databases[@]}"; do
  rm "$runtime_home/$name"
  mkdir "$runtime_home/$name"
  runtime_refused "$name deve ser arquivo, não diretório" "${runtime_entries[@]}"
  rmdir "$runtime_home/$name"
  printf '%s' "RUNTIME-FIXTURE-$name" > "$runtime_home/$name"
done
for name in goals_2.sqlite logs_3.sqlite memories_2.sqlite queue_2.sqlite; do
  printf '%s' 'UNKNOWN-VERSION-FIXTURE' > "$runtime_home/$name"
  runtime_refused "recusa versão desconhecida $name" "${runtime_entries[@]}" "$name"
  rm "$runtime_home/$name"
done
for name in .sandbox installation_id goals_1.sqlite; do
  if [ "$name" = .sandbox ]; then rmdir "$runtime_home/$name"; else rm "$runtime_home/$name"; fi
  node -e 'require("node:fs").symlinkSync(process.argv[1],process.argv[2],"junction")' "$(nativepath "$SP/link-target")" "$(nativepath "$runtime_home/$name")"
  runtime_refused "recusa runtime por link $name" "${runtime_entries[@]}"
  node -e 'require("node:fs").unlinkSync(process.argv[1])' "$(nativepath "$runtime_home/$name")"
  if [ "$name" = .sandbox ]; then mkdir "$runtime_home/$name"
  elif [ "$name" = installation_id ]; then printf '%036d' 0 > "$runtime_home/$name"
  else printf '%s' "RUNTIME-FIXTURE-$name" > "$runtime_home/$name"; fi
done
for name in AGENTS.md config.toml; do
  printf '%s' 'INSTRUCTION-WITH-RUNTIME-FIXTURE' > "$runtime_home/$name"
  runtime_refused "recusa $name mesmo com runtime compatível" "${runtime_entries[@]}" "$name"
  rm "$runtime_home/$name"
done
mkdir "$runtime_home/plugins"
runtime_refused 'recusa plugins mesmo com runtime compatível' "${runtime_entries[@]}" plugins
rmdir "$runtime_home/plugins"
rm "$runtime_home/installation_id"
for name in "${runtime_databases[@]}"; do rm "$runtime_home/$name"; done
rmdir "$runtime_home/.sandbox"
for name in AGENTS.md AGENTS.override.md config.toml; do
  printf '%s\n' 'INSTRUCTION-FIXTURE-NOT-FOR-MODEL' > "$runtime_home/$name"
  refused_probe "recusa home com $name"
  rm "$runtime_home/$name"
done
for name in plugins skills; do mkdir "$runtime_home/$name";refused_probe "recusa extensão $name";rmdir "$runtime_home/$name";done
home_link="$SP/home-link"
node -e 'require("node:fs").symlinkSync(process.argv[1],process.argv[2],"junction")' "$(nativepath "$runtime_home")" "$(nativepath "$home_link")"
home_selected="$home_link"; refused_probe 'recusa home por link'
node -e 'require("node:fs").unlinkSync(process.argv[1])' "$(nativepath "$home_link")"
home_selected="$runtime_home"
node -e 'require("node:fs").symlinkSync(process.argv[1],process.argv[2],"junction")' "$(nativepath "$SP/link-target")" "$(nativepath "$runtime_home/auth")"
refused_probe 'recusa entrada por link no home'
node -e 'require("node:fs").unlinkSync(process.argv[1])' "$(nativepath "$runtime_home/auth")"
for field in version cli-hash profile-hash runtime-hash tools auth; do
  cap_selected="$SP/cap-$field.json"
  node "$SP/mutate-cap.mjs" "$(nativepath "$cap")" "$(nativepath "$cap_selected")" "$field"
  refused_probe "recusa recibo adulterado em $field"
done
cap_selected="$cap"
printf '%s\n' 'codex-cli 0.0.0' > "$fake.version"
refused_probe 'recusa versão instalada diferente do perfil'
rm "$fake.version"
printf '\n' >> "$fake"; refused_probe 'recusa hash do CLI modificado';cp "$fake.original" "$fake"

dispatch
assert_eq 0 "$code" 'dreaming-codex/2 request sintética usa adapter fixo'
assert_eq 1 "$(dispatch_count)" 'dreaming-codex/2 dispatch único sem retry'
assert_file "$output_selected" 'dreaming-codex/3 JSONL bruto salvo no destino explícito'
if [ "$code" -eq 0 ]; then
  assert_eq complete "$(jqkey status <<< "$out")" 'dreaming-codex/3 runtime normaliza resposta'
  hash="$(sha256sum < "$output_selected")"
  assert_eq "${hash%% *}" "$(jqkey raw_sha256 <<< "$out")" 'dreaming-codex/3 runtime vincula raw'
fi
capture="$(cat "$fake.capture")"
assert_eq "$(cat "$request")" "$(jqkey input <<< "$capture")" 'dreaming-codex/2 request passa só por stdin'
assert_eq "$(nativepath "$runtime_home")" "$(jqkey environment CODEX_HOME <<< "$capture")" 'dreaming-codex/2 home escolhido explicitamente'
for secret in AUDORA-PARENT-ANTHROPIC AUDORA-PARENT-OPENAI AUDORA-PARENT-CODEX-HOME AUDORA-PARENT-CODEX-ID AUDORA-PARENT-ACCOUNT AUTH-OPAQUE-FIXTURE-DO-NOT-READ; do
  assert_not_contains "$capture" "$secret" 'dreaming-codex/2 ambiente pai e auth opaca não entram na chamada'
  assert_not_contains "$out" "$secret" 'dreaming-codex/3 segredo sintético não entra no envelope'
done
for flag in --no-daemon --ignore-user-config --ignore-rules --ephemeral --strict-config --json --output-schema --sandbox --model; do assert_contains "$capture" "$flag" 'dreaming-codex/2 flags do perfil presentes';done
assert_not_contains "$capture" --dangerously-bypass 'dreaming-codex/2 nenhum bypass'
assert_not_contains "$capture" --trust 'dreaming-codex/2 nenhuma confiança persistida'
assert_eq disabled "$(jqkey catalog models 0 shell_type <<< "$capture")" 'dreaming-codex/2 catálogo sem shell'
assert_eq null "$(jqkey catalog models 0 apply_patch_tool_type <<< "$capture")" 'dreaming-codex/2 catálogo sem patch'
assert_eq '[]' "$(jqkey catalog models 0 experimental_supported_tools <<< "$capture")" 'dreaming-codex/2 catálogo sem tools experimentais'
assert_eq false "$(jqkey config features.multi_agent <<< "$capture")" 'perfil-codex-sem-avisos/1 desabilita multi_agent pela chave atual'
assert_eq true "$(jqkey config suppress_unstable_features_warning <<< "$capture")" 'perfil-codex-sem-avisos/1 suprime aviso de recurso experimental'
assert_eq absent "$(perl -MJSON::PP -0777 -e 'my $d=decode_json(join "",<STDIN>);print exists($d->{config}{"features.collab"})?"present":"absent"' <<< "$capture")" 'perfil-codex-sem-avisos/1 remove chave exata features.collab'
assert_contains "$(jqkey schema properties <<< "$capture")" decision 'dreaming-codex/2 schema fixo do evaluator'

printf '%s\n' malformed > "$fake.mode";output_selected="$SP/malformed.jsonl";dispatch
assert_eq 2 "$code" 'dreaming-codex/3 raw malformado falha no parser'
assert_eq 2 "$(dispatch_count)" 'dreaming-codex/3 falha de parsing não causa retry'
assert_file "$output_selected" 'dreaming-codex/3 erro preserva raw para inspeção'
printf '%s\n' timeout > "$fake.mode";output_selected="$SP/timeout.jsonl";dispatch 1
assert_eq 1 "$code" 'dreaming-codex/2 timeout interrompe processo fictício'
assert_eq 3 "$(dispatch_count)" 'dreaming-codex/2 timeout não causa retry'
assert_contains "$out" timeout 'dreaming-codex/3 timeout explicita resultado desconhecido'
printf '%s\n' large > "$fake.mode";output_selected="$SP/large-output.jsonl";dispatch
assert_eq 1 "$code" 'dreaming-codex/3 limite de raw interrompe saída fictícia'
assert_eq 4 "$(dispatch_count)" 'dreaming-codex/3 limite não causa retry'
assert_contains "$out" output-limit 'dreaming-codex/3 limite reportado'
raw_size="$(wc -c < "$output_selected" | tr -d ' ')"
if [ "$raw_size" -le 2097152 ];then ok;else ko 'dreaming-codex/3 raw não ultrapassa limite';fi

printf '%s\n' valid > "$fake.mode"
output_selected="$SP/existing.jsonl";printf '%s\n' PRESERVE-EXISTING > "$output_selected"
dispatch
if [ "$code" -ne 0 ];then ok;else ko 'dreaming-codex/3 raw existente não é sobrescrito';fi
assert_eq PRESERVE-EXISTING "$(cat "$output_selected")" 'dreaming-codex/3 destino existente preservado'
assert_eq 4 "$(dispatch_count)" 'dreaming-codex/2 destino inválido impede dispatch'
request_selected="$SP/large-request.json";output_selected="$SP/unused-output.jsonl"
node -e 'require("node:fs").writeFileSync(process.argv[1],Buffer.alloc(1048577,32))' "$(nativepath "$request_selected")"
dispatch
assert_eq 2 "$code" 'dreaming-codex/2 request excedente recusada'
assert_eq 4 "$(dispatch_count)" 'dreaming-codex/2 request excedente não chega ao CLI'
assert_no_file "$output_selected" 'dreaming-codex/2 request excedente não cria raw'
report
