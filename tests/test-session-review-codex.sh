#!/usr/bin/env bash
# propostas-codex-integradas: somente fixtures locais, sem rede/modelo/auth real.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
q() { perl -MJSON::PP -MEncode=encode -0777 -e 'my$d=decode_json(join"",<STDIN>);for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->utf8->encode($d):defined($d)?encode("UTF-8",$d):"null"' "$@"; }
mkdir -p "$SP/no-external"
export AUDORA_INTEGRATED_EXTERNAL_MARKER="$SP/forbidden-external"
for cli in codex claude curl wget git; do
  cat > "$SP/no-external/$cli" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$0" > "$AUDORA_INTEGRATED_EXTERNAL_MARKER"
exit 90
SH
  chmod +x "$SP/no-external/$cli"
done
export PATH="$SP/no-external:$PATH"
cat > "$SP/fixture.pl" <<'PERL'
 use strict;use warnings;use utf8;my$root=shift;my$j=JSON::PP->new->canonical->utf8;
 my$sid="codex-proposals-fixture";my$text="Trecho escolhido da fixture.";
 my@lines=map{$j->encode($_)}({type=>"session_meta",payload=>{id=>$sid,cwd=>abs_path($root),base_instructions=>"UNSELECTED_SYSTEM_CANARY"}},{type=>"response_item",payload=>{type=>"message",role=>"assistant",content=>[{type=>"output_text",text=>$text},{type=>"output_text",text=>"UNSELECTED_TEXT_CANARY"}]}});
 my$raw=join("\n",@lines)."\n";my$m={schema_version=>1,kind=>"operator-selected-conversation-window",snapshot_sha256=>sha256_hex($raw),selected_bytes=>length$raw,selected_lines=>scalar@lines,session_id_sha256=>sha256_hex(encode("UTF-8",$sid)),line_map=>[map{{snapshot_line=>$_+1,original_line=>$_+31,sha256=>sha256_hex($lines[$_])}}0..$#lines],source_path=>"/unselected/private/conversation.jsonl"};my$mr=$j->encode($m);my$b=encode("UTF-8",$text);
 my$s={schema_version=>1,kind=>"session-review-selection",snapshot_sha256=>sha256_hex($raw),manifest_sha256=>sha256_hex($mr),excerpts=>[{line=>2,pointer=>"/payload/content/0/text",start_byte=>0,end_byte=>length$b,sha256=>sha256_hex($b)}]};
 for my$p(["snapshot.jsonl",$raw],["manifest.json",$mr],["selection.json",$j->encode($s)]){open my$f,">:raw","$root/$p->[0]"or die$!;print{$f}$p->[1];close$f or die$!}
PERL
INTEGRATION="$ROOT/hooks/session-review-codex"
nativepath() { case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) cygpath -w "$1" ;; *) printf '%s' "$1" ;; esac; }
fixture() {
  project="$SP/$1"; mkdir -p "$project/docs/audora/memory"
  printf '# Memória\nIntacta.\n' > "$project/MEMORY.md"
  printf '# PRD\nIntacto.\n' > "$project/PRD.md"
  printf 'nó intacto\n' > "$project/docs/audora/memory/n1.md"
  perl -MJSON::PP -MDigest::SHA=sha256_hex -MEncode=encode -MCwd=abs_path "$SP/fixture.pl" "$project" || { ko 'fixture sintética inválida'; report; exit 1; }
  source_args=(--root "$project" --snapshot "$project/snapshot.jsonl" --manifest "$project/manifest.json" --selection "$project/selection.json")
  local_receipt="$(bash "$ROOT/hooks/session-review" prepare "${source_args[@]}" 2>"$SP/local.err")"; local_code=$?
  assert_eq 0 "$local_code" 'propostas-codex-integradas/1 prévia válida pelo prepare local real'
  if [ "$local_code" -ne 0 ]; then printf '%s\n%s\n' "$local_receipt" "$(cat "$SP/local.err")" >&2; report; exit 1; fi
  preview="$project/$(q preview <<< "$local_receipt")"
  assert_file "$preview" 'propostas-codex-integradas/1 prévia local presente'
  allow_flags=(--allow-model --acknowledge-unknown-cost)
}
prepare_now() { out="$(bash "$INTEGRATION" prepare "${source_args[@]}" --preview "$preview" "$@" 2>"$SP/prepare.err")"; code=$?; }
prepare_ok() {
  prepare_now
  assert_eq 0 "$code" 'propostas-codex-integradas/1 prepare Codex offline aceita prévia verificada'
  if [ "$code" -ne 0 ]; then printf '%s\n%s\n' "$out" "$(cat "$SP/prepare.err")" >&2; report; exit 1; fi
  prepared="$out"; request="$project/$(q request <<< "$prepared")"
  assert_file "$request" 'propostas-codex-integradas/1 pedido gravado integralmente'
  assert_eq session-review-codex-prepared "$(q kind <<< "$prepared")" 'propostas-codex-integradas/1 recibo próprio'
  assert_eq "$(sha256sum < "$request" | cut -d' ' -f1)" "$(q id <<< "$prepared")" 'propostas-codex-integradas/1 ID é hash dos bytes de request com newline'
  assert_eq "$(q id <<< "$prepared")" "$(q request_sha256 <<< "$prepared")" 'propostas-codex-integradas/1 hash do pedido no recibo'
  assert_eq "$(sha256sum < "$preview" | cut -d' ' -f1)" "$(q preview_sha256 <<< "$prepared")" 'propostas-codex-integradas/1 hash da prévia verificada'
  assert_eq 0 "$(q model_calls <<< "$prepared")" 'propostas-codex-integradas/1 preparo não chama modelo'
  assert_not_contains "$(cat "$request")" UNSELECTED_SYSTEM_CANARY 'propostas-codex-integradas/1 não exporta system metadata'
  assert_not_contains "$(cat "$request")" UNSELECTED_TEXT_CANARY 'propostas-codex-integradas/1 não exporta campo não escolhido'
  assert_not_contains "$(cat "$request")" /unselected/private 'propostas-codex-integradas/1 não segue nem exporta source_path'
  assert_not_contains "$(cat "$request")" snapshot_sha256 'propostas-codex-integradas/1 request não leva snapshot ou manifesto'
  assert_eq 'Trecho escolhido da fixture.' "$(q excerpts 0 text < "$request")" 'propostas-codex-integradas/1 texto selecionado preservado'
  assert_eq 1 "$(q excerpts 0 excerpt_index < "$request")" 'propostas-codex-integradas/1 índice de citação começa em1'
  assert_empty "$(cat "$SP/prepare.err")" 'propostas-codex-integradas/1 preparo sem warnings'
  assert_no_file "$SP/forbidden-external" 'propostas-codex-integradas/1 preparo não chama CLI/rede/Git'
}
canonical_state() { sha256sum "$project/MEMORY.md" "$project/PRD.md" "$project/docs/audora/memory/n1.md"; }
input_state() { sha256sum "$project/snapshot.jsonl" "$project/manifest.json" "$project/selection.json" "$preview" "$request"; }
fixture prepare-only
prepare_ok
if [ "${1-}" = --prepare-only ]; then report; exit $?; fi
before_request="$(sha256sum < "$request")"; before_canonical="$(canonical_state)"; prepare_now
assert_eq 3 "$code" 'propostas-codex-integradas/5 prepare existente não é sobrescrito'
assert_contains "$out" output_exists 'propostas-codex-integradas/5 erro explícito de destino existente'
assert_eq "$before_request" "$(sha256sum < "$request")" 'propostas-codex-integradas/5 pedido existente preservado'
assert_eq "$before_canonical" "$(canonical_state)" 'propostas-codex-integradas/5 memória preservada no prepare'
fixture prepare-tampered
perl -MJSON::PP -0777 -pi -e '$j=JSON::PP->new->canonical->utf8;$p=$j->decode($_);$p->{human_review_required}=JSON::PP::false;$_=$j->encode($p)' "$preview"
before_canonical="$(canonical_state)"; prepare_now
assert_eq 2 "$code" 'propostas-codex-integradas/1 prepare recusa prévia adulterada'
assert_no_file "$project/.audora/session-codex" 'propostas-codex-integradas/1 prepare inválido não publica pedido parcial'
assert_eq "$before_canonical" "$(canonical_state)" 'propostas-codex-integradas/5 prepare inválido preserva memória'
fixture prepare-unknown
prepare_now --unknown forbidden
assert_eq 2 "$code" 'propostas-codex-integradas/1 prepare recusa argumento desconhecido'
assert_no_file "$project/.audora/session-codex" 'propostas-codex-integradas/1 uso inválido não publica pedido'

# Canary só na entrada Node direta: startup do Bash externo não é controlado aqui.
fixture ambient-validator
printf 'printf startup > "$AUDORA_AMBIENT_MARKER"\n' > "$SP/ambient.sh"
export AUDORA_AMBIENT_MARKER="$SP/ambient-called"
bash_native="$(nativepath "$(command -v bash)")"
out="$(env BASH_ENV="$(nativepath "$SP/ambient.sh")" ENV="$(nativepath "$SP/ambient.sh")" node "$ROOT/hooks/session-review-codex.mjs" prepare --bash-bin "$bash_native" "${source_args[@]}" --preview "$preview" 2>"$SP/ambient.err")"; code=$?
assert_eq 0 "$code" 'propostas-codex-integradas/5 validator opera com ambiente de startup removido'
assert_no_file "$SP/ambient-called" 'propostas-codex-integradas/5 validator não executa BASH_ENV/ENV ambient'
assert_empty "$(cat "$SP/ambient.err")" 'propostas-codex-integradas/5 canário de ambiente sem warning'

fake_dir="$SP/fake"; runtime_home="$SP/home"; mkdir -p "$fake_dir" "$runtime_home"
fake="$fake_dir/fake-codex.js"
cat > "$fake" <<'JS'
#!/usr/bin/env node
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const dir=path.dirname(process.argv[1]),args=process.argv.slice(2);
fs.appendFileSync(path.join(dir,'invocations.log'),JSON.stringify(args)+'\n');
if(args.includes('--version')){console.log('codex-cli 0.169.0-alpha.11.1');process.exit(0)}
const bytes=fs.readFileSync(0),request=JSON.parse(bytes.toString('utf8'));
fs.appendFileSync(path.join(dir,'calls.log'),JSON.stringify({args,request,input_sha256:crypto.createHash('sha256').update(bytes).digest('hex'),home:process.env.CODEX_HOME,fake_auth_visible:process.env.OPENAI_API_KEY||null})+'\n');
const mode=fs.existsSync(path.join(dir,'mode'))?fs.readFileSync(path.join(dir,'mode'),'utf8').trim():'';
if(mode==='runtime-fail'){process.stdout.write(JSON.stringify({type:'thread.started',thread_id:'partial'})+'\n');process.exit(7)}
if(mode==='timeout'){console.log(JSON.stringify({type:'thread.started',thread_id:'partial'}));setInterval(()=>{},1000);return}
if(mode==='malformed-transport'){process.stdout.write('{invalid}\n');process.exit(0)}
if(mode==='source-drift'){fs.appendFileSync(fs.readFileSync(path.join(dir,'side-target'),'utf8').trim(),' ')}
if(mode==='run-canary'){const base=fs.readFileSync(path.join(dir,'side-target'),'utf8').trim(),run=fs.readdirSync(base,{withFileTypes:true}).find(e=>e.isDirectory());if(!run)throw new Error('fixture sem tentativa');fs.writeFileSync(path.join(base,run.name,'run.json'),'RUN_CANARY_DO_NOT_OVERWRITE\n')}
let p={observation:'Observação da fixture.',interpretation:'Interpretação não verificada.',recommendation:'Revisar os dados escolhidos.',limitations:'Uma sessão não demonstra recorrência.',excerpt_indexes:[1]};
let reply={proposals:[p]};
if(mode==='empty')reply.proposals=[];
if(mode==='bad-citation')p.excerpt_indexes=[2];
if(mode==='duplicate-citation')p.excerpt_indexes=[1,1];
if(mode==='six')reply.proposals=Array.from({length:6},()=>({...p}));
if(mode==='field-over')p.observation='é'.repeat(1001);
if(mode==='total-over'){reply.proposals=Array.from({length:5},()=>({observation:'x'.repeat(800),interpretation:'x'.repeat(800),recommendation:'x'.repeat(800),limitations:'x'.repeat(800),excerpt_indexes:[1]}));reply.proposals[0].observation+='x'}
if(mode==='extra-response')reply.approved=true;
if(mode==='extra-proposal')p.approved=true;
let text=JSON.stringify(reply);
if(mode==='duplicate-response')text='{"proposals":'+JSON.stringify(reply.proposals)+',"pro\\u0070osals":'+JSON.stringify(reply.proposals)+'}';
if(mode==='duplicate-field'){const field='"observation":'+JSON.stringify(p.observation);text=text.replace(field,field+',"obs\\u0065rvation":'+JSON.stringify(p.observation))}
if(mode==='invalid-response')text='{not-json}';
const events=[{type:'thread.started',thread_id:'fixture-thread'},{type:'turn.started'},{type:'item.completed',item:{id:'message-1',type:'agent_message',text}}];
if(mode==='tool')events.push({type:'item.started',item:{id:'tool-1',type:'command_execution',command:'DO-NOT-EXECUTE'}});
if(mode!=='truncated')events.push({type:'turn.completed',usage:{input_tokens:0,cached_input_tokens:0,output_tokens:0}});
for(const event of events)console.log(JSON.stringify(event));
JS
chmod +x "$fake"
printf 'fixture-auth-opaque-do-not-read\n' > "$runtime_home/auth.json"
cat > "$SP/capability.mjs" <<'JS'
import fs from 'node:fs';import crypto from 'node:crypto';import{pathToFileURL}from'node:url';
const [adapter,file,dest,mode]=process.argv.slice(2),a=await import(pathToFileURL(adapter));
const sha=b=>crypto.createHash('sha256').update(b).digest('hex'),runtime=a.runtimeIdentity();
const cap={schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli:{path:fs.realpathSync(file),sha256:sha(fs.readFileSync(file)),version:'codex-cli 0.169.0-alpha.11.1',interpreter:runtime},runtime,profile_sha256:a.describeProfile().profile_sha256,wire_proof:{transport:'loopback-http-fake-provider',model:'audora-capability-fixture',tools:[],tool_choice:'auto',fake_auth_only:true,instructions_sentinel_absent:true,baseline_tools_present:true,first_request_only:true,no_inference:true,request_sha256:'a'.repeat(64),session_review:{tools:[],tool_choice:'auto',no_inference:true,request_sha256:'b'.repeat(64)}}};
if(mode==='missing-role')delete cap.wire_proof.session_review;
if(mode==='role-tools')cap.wire_proof.session_review.tools=['exec_command'];
if(mode==='role-choice')cap.wire_proof.session_review.tool_choice='required';
if(mode==='role-inference')cap.wire_proof.session_review.no_inference=false;
if(mode==='stale-profile')cap.profile_sha256='0'.repeat(64);
fs.writeFileSync(dest,JSON.stringify(cap)+'\n');
JS
calls() { if [ -f "$fake_dir/calls.log" ]; then wc -l < "$fake_dir/calls.log" | tr -d ' '; else printf 0; fi; }
invocations() { if [ -f "$fake_dir/invocations.log" ]; then wc -l < "$fake_dir/invocations.log" | tr -d ' '; else printf 0; fi; }
runtime_fixture() {
  fixture "$1"; prepare_ok
  printf '%s' "${2-}" > "$fake_dir/mode"
  cap="$project/capability.json"
  node "$SP/capability.mjs" "$ROOT/hooks/dream-codex.mjs" "$fake" "$cap" "${3-good}" || { ko 'fixture CAP inválida'; report; exit 1; }
  local dispatch_seconds=15
  # Só a fixture deliberadamente pendente disputa o deadline curto.
  if [ "${2-}" = timeout ]; then dispatch_seconds=1; fi
  runtime_args=(--request "$request" --model audora-model-fixture --codex-bin "$fake" --codex-home "$runtime_home" --capability-file "$cap" --timeout-seconds "$dispatch_seconds")
}
run_now() { out="$(env OPENAI_API_KEY=FAKE-ENV-ONLY bash "$INTEGRATION" run "${source_args[@]}" --preview "$preview" "${runtime_args[@]}" "${allow_flags[@]}" "$@" 2>"$SP/run.err")"; code=$?; }
preserved() {
  assert_eq "$before_canonical" "$(canonical_state)" "propostas-codex-integradas/5 $1 memória preservada"
  assert_no_file "$project/docs/audora/provenance" "propostas-codex-integradas/5 $1 não ativa store/política"
  assert_empty "$(cat "$SP/run.err")" "propostas-codex-integradas/5 $1 sem stderr privado/warning"
  assert_no_file "$SP/forbidden-external" "propostas-codex-integradas/5 $1 sem executáveis externos não selecionados"
}
artifact_hashes() {
  for artifact in request raw adapter drafts package; do
    file="$(q artifacts "$artifact" path <<< "$out")"; digest="$(q artifacts "$artifact" sha256 <<< "$out")"
    assert_file "$project/$file" "propostas-codex-integradas/4 artefato $artifact presente"
    if [ -f "$project/$file" ]; then assert_eq "$(sha256sum < "$project/$file" | cut -d' ' -f1)" "$digest" "propostas-codex-integradas/4 hash $artifact correto"; fi
    case "$file" in /*|*..*|*:*|null) ko "propostas-codex-integradas/4 path $artifact deve ser relativo seguro" ;; *) ok ;; esac
  done
}
run_canary_case() {
  runtime_fixture run-canary run-canary
  runs_dir="$project/.audora/session-codex/$(q id <<< "$prepared")/runs"
  printf '%s' "$(nativepath "$runs_dir")" > "$fake_dir/side-target"
  before_canonical="$(canonical_state)"; before_calls="$(calls)"; run_now
  assert_eq 3 "$code" 'propostas-codex-integradas/5 run.json concorrente impede overwrite'
  canary_path="$(find "$runs_dir" -name run.json -type f)"
  assert_file "$canary_path" 'propostas-codex-integradas/5 canário run.json permanece'
  if [ -f "$canary_path" ]; then assert_eq "$(printf 'RUN_CANARY_DO_NOT_OVERWRITE\n' | sha256sum | cut -d' ' -f1)" "$(sha256sum < "$canary_path" | cut -d' ' -f1)" 'propostas-codex-integradas/5 bytes do canário run.json preservados'; fi
  assert_no_file "$project/.audora/session-proposals" 'propostas-codex-integradas/5 conflito run.json recusa antes de propose'
  assert_eq 1 "$(( $(calls)-before_calls ))" 'propostas-codex-integradas/5 canário não provoca novo dispatch'
  preserved run-canary
}
if [ "${1-}" = --run-canary-only ]; then run_canary_case; report; exit $?; fi
runtime_fixture successful
before_canonical="$(canonical_state)"; before_inputs="$(input_state)"; before_calls="$(calls)"; run_now
assert_eq 0 "$code" 'propostas-codex-integradas/3 CLI fictício integra verify/adapter/propose reais'
if [ "$code" -ne 0 ]; then printf '%s\n%s\n' "$out" "$(cat "$SP/run.err")" >&2; report; exit 1; fi
assert_eq complete "$(q status <<< "$out")" 'propostas-codex-integradas/4 run completo'
assert_eq 1 "$(( $(calls)-before_calls ))" 'propostas-codex-integradas/4 somente um dispatch CLI'
assert_eq 1 "$(q cli_dispatches <<< "$out")" 'propostas-codex-integradas/4 contador CLI observado separado'
assert_eq null "$(q model_calls <<< "$out")" 'propostas-codex-integradas/4 inferências efetivas desconhecidas'
assert_eq null "$(q cost_usd <<< "$out")" 'propostas-codex-integradas/4 USD não estimado'
assert_eq null "$(q model resolved <<< "$out")" 'propostas-codex-integradas/4 modelo efetivo desconhecido'
assert_eq operator-supplied-unverified "$(q model identity <<< "$out")" 'propostas-codex-integradas/4 identidade explícita não verificada'
assert_eq unsupported "$(q publication <<< "$out")" 'propostas-codex-integradas/4 executor não autoriza publicação'
assert_eq true "$(q human_review_required <<< "$out")" 'propostas-codex-integradas/4 revisão humana obrigatória'
artifact_hashes
package="$project/$(q artifacts package path <<< "$out")"; package_before="$(sha256sum < "$package")"
assert_eq session-review-proposals "$(q kind < "$package")" 'propostas-codex-integradas/3 pacote usa contrato local existente'
assert_eq 0 "$(q model_calls < "$package")" 'propostas-codex-integradas/4 empacotamento local mantém contador próprio0'
assert_eq inconclusive "$(q status < "$package")" 'propostas-codex-integradas/4 pacote continua inconclusivo'
assert_eq single-session "$(q scope < "$package")" 'propostas-codex-integradas/4 sem sessões inventadas'
assert_eq not-demonstrated "$(q generalization < "$package")" 'propostas-codex-integradas/4 sem generalização'
assert_eq 1 "$(q proposals 0 evidence 0 excerpt_index < "$package")" 'propostas-codex-integradas/3 citação expandida pelo propose real'
assert_eq "$before_inputs" "$(input_state)" 'propostas-codex-integradas/5 sucesso preserva inputs'
preserved successful
stdin_sha="$(tail -n 1 "$fake_dir/calls.log" | q input_sha256)"
assert_eq "$(sha256sum < "$request" | cut -d' ' -f1)" "$stdin_sha" 'propostas-codex-integradas/1 CLI recebe somente bytes do request selecionado'
assert_eq null "$(tail -n 1 "$fake_dir/calls.log" | q fake_auth_visible)" 'propostas-codex-integradas/5 ambiente não encaminha chave fake herdada'
before_calls="$(calls)"; run_now
assert_eq 3 "$code" 'propostas-codex-integradas/5 pacote existente é recusado'
assert_eq "$package_before" "$(sha256sum < "$package")" 'propostas-codex-integradas/5 pacote existente não é sobrescrito'
preserved existing-package

runtime_fixture empty empty
before_canonical="$(canonical_state)"; run_now
assert_eq 0 "$code" 'propostas-codex-integradas/3 ausência de propostas é válida'
assert_eq no-proposals "$(q outcome <<< "$out")" 'propostas-codex-integradas/3 recibo não inventa sugestão'
assert_eq 0 "$(q proposal_count <<< "$out")" 'propostas-codex-integradas/3 contagem vazia observada'
preserved empty

for mode in missing-role role-tools role-choice role-inference stale-profile; do
  runtime_fixture "cap-$mode" valid "$mode"
  before_canonical="$(canonical_state)"; before_calls="$(calls)"; run_now
  assert_eq 3 "$code" "propostas-codex-integradas/2 CAP $mode recusado"
  assert_eq "$before_calls" "$(calls)" "propostas-codex-integradas/2 CAP $mode impede dispatch"
  assert_no_file "$project/.audora/session-proposals" "propostas-codex-integradas/2 CAP $mode sem pacote"
  preserved "$mode"
done

for mode in no-allow no-cost wrong-request tampered-preview; do
  runtime_fixture "preflight-$mode"
  case "$mode" in
    no-allow) allow_flags=(--acknowledge-unknown-cost) ;;
    no-cost) allow_flags=(--allow-model) ;;
    wrong-request) printf ' ' >> "$request" ;;
    tampered-preview) perl -MJSON::PP -0777 -pi -e '$j=JSON::PP->new->canonical->utf8;$p=$j->decode($_);$p->{excerpts}[0]{text}="FORGED";$_=$j->encode($p)' "$preview" ;;
  esac
  before_canonical="$(canonical_state)"; before_calls="$(calls)"; before_probes="$(invocations)"; run_now
  assert_eq 2 "$code" "propostas-codex-integradas/1–2 preflight $mode recusado"
  assert_eq "$before_calls" "$(calls)" "propostas-codex-integradas/2 $mode sem dispatch"
  assert_eq "$before_probes" "$(invocations)" "propostas-codex-integradas/2 $mode antes de probe do CLI"
  assert_no_file "$project/.audora/session-proposals" "propostas-codex-integradas/2 $mode sem pacote"
  preserved "$mode"
done

runtime_fixture outside-request
cp "$request" "$SP/outside-request.json"; runtime_args[1]="$SP/outside-request.json"
before_canonical="$(canonical_state)"; before_calls="$(calls)"; before_probes="$(invocations)"; run_now
assert_eq 3 "$code" 'propostas-codex-integradas/5 request fora da raiz recusado'
assert_eq "$before_calls" "$(calls)" 'propostas-codex-integradas/5 request externo não dispara CLI'
assert_eq "$before_probes" "$(invocations)" 'propostas-codex-integradas/5 request externo recusado antes de probe'
assert_no_file "$project/.audora/session-proposals" 'propostas-codex-integradas/5 request externo sem pacote'
preserved outside-request

runtime_fixture linked-request
alias_path="$project/request-alias"
node -e 'require("node:fs").symlinkSync(process.argv[1],process.argv[2],"junction")' "$(nativepath "$(dirname "$request")")" "$(nativepath "$alias_path")"; alias_code=$?
assert_eq 0 "$alias_code" 'fixture alias de request criada no diretório próprio'
if [ "$alias_code" -eq 0 ]; then
  runtime_args[1]="$alias_path/request.json"; before_canonical="$(canonical_state)"; before_calls="$(calls)"; run_now
  assert_eq 3 "$code" 'propostas-codex-integradas/5 request por alias recusado'
  assert_eq "$before_calls" "$(calls)" 'propostas-codex-integradas/5 alias não dispara CLI'
  assert_no_file "$project/.audora/session-proposals" 'propostas-codex-integradas/5 alias sem pacote'
  preserved linked-request
  node -e 'require("node:fs").unlinkSync(process.argv[1])' "$(nativepath "$alias_path")"
fi

for mode in bad-citation duplicate-citation six field-over total-over extra-response extra-proposal duplicate-response duplicate-field invalid-response malformed-transport truncated tool; do
  runtime_fixture "invalid-$mode" "$mode"
  before_canonical="$(canonical_state)"; before_inputs="$(input_state)"; before_calls="$(calls)"; run_now
  assert_eq 2 "$code" "propostas-codex-integradas/3 resposta $mode recusada"
  assert_eq 1 "$(( $(calls)-before_calls ))" "propostas-codex-integradas/3 $mode sem retry"
  assert_no_file "$project/.audora/session-proposals" "propostas-codex-integradas/3 $mode não cria pacote válido"
  assert_eq "$before_inputs" "$(input_state)" "propostas-codex-integradas/5 $mode inputs intactos"
  preserved "$mode"
done

for mode in runtime-fail timeout; do
  runtime_fixture "unknown-$mode" "$mode"
  before_canonical="$(canonical_state)"; before_calls="$(calls)"; run_now
  assert_eq 1 "$code" "propostas-codex-integradas/3 $mode é resultado desconhecido"
  assert_eq unknown-outcome "$(q status <<< "$out")" "propostas-codex-integradas/3 $mode estado honesto"
  assert_eq 1 "$(( $(calls)-before_calls ))" "propostas-codex-integradas/3 $mode sem retry automático"
  assert_no_file "$project/.audora/session-proposals" "propostas-codex-integradas/3 $mode sem pacote"
  raw_artifact="$(q artifacts raw path <<< "$out")"
  assert_file "$project/$raw_artifact" "propostas-codex-integradas/4 $mode preserva JSONL parcial"
  if [ -f "$project/$raw_artifact" ]; then assert_eq "$(sha256sum < "$project/$raw_artifact" | cut -d' ' -f1)" "$(q artifacts raw sha256 <<< "$out")" "propostas-codex-integradas/4 $mode liga hash parcial"; fi
  preserved "$mode"
done

runtime_fixture source-drift source-drift
printf '%s' "$(nativepath "$preview")" > "$fake_dir/side-target"
before_canonical="$(canonical_state)"; before_calls="$(calls)"; run_now
assert_eq 2 "$code" 'propostas-codex-integradas/3 prévia muda durante dispatch e é recusada'
assert_eq 1 "$(( $(calls)-before_calls ))" 'propostas-codex-integradas/3 drift não provoca retry'
assert_no_file "$project/.audora/session-proposals" 'propostas-codex-integradas/3 drift não cria pacote'
preserved source-drift
run_canary_case

cat > "$SP/invalid-execute.mjs" <<'JS'
import{pathToFileURL}from'node:url';
const[adapter,file,home,cap,request,out,mode]=process.argv.slice(2),{execute}=await import(pathToFileURL(adapter));
let o={'codex-bin':file,'codex-home':home,'capability-file':cap,model:'audora-model-fixture',request,'raw-output':out,'timeout-seconds':'1',role:'session-review'};
if(mode==='extra')o.unknown='forbidden';if(mode==='type')o.model=123;if(mode==='role')o.role='unknown-role';
try{await execute(o);console.log('{"status":"unexpected-success"}');process.exitCode=0}catch(e){console.log(JSON.stringify({error:e.code||'error'}));process.exitCode=e.exit||2}
JS
runtime_fixture execute-invalid
for mode in extra type role; do
  before_probes="$(invocations)"; before_calls="$(calls)"
  result="$(node "$SP/invalid-execute.mjs" "$ROOT/hooks/dream-codex.mjs" "$fake" "$runtime_home" "$cap" "$request" "$project/should-not-exist.jsonl" "$mode" 2>"$SP/execute.err")"; execute_code=$?
  assert_eq 2 "$execute_code" "propostas-codex-integradas/2 execute valida $mode com parser comum"
  assert_eq "$before_probes" "$(invocations)" "propostas-codex-integradas/2 execute $mode antes do CLI"
  assert_eq "$before_calls" "$(calls)" "propostas-codex-integradas/2 execute $mode não dispara"
  assert_no_file "$project/should-not-exist.jsonl" "propostas-codex-integradas/2 execute $mode sem artefato parcial"
  assert_empty "$(cat "$SP/execute.err")" "propostas-codex-integradas/2 execute $mode erro estruturado"
done
report
