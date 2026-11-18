#!/usr/bin/env bash
# dreaming-codex/4: somente fixtures locais, sem provedor real.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
q() { perl -MJSON::PP -0777 -e '$d=decode_json(join "",<STDIN>);for $k(@ARGV){$d=ref($d) eq "ARRAY"?$d->[$k]:$d->{$k}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
out="$(bash "$ROOT/tests/dream-evals.sh" --provider codex 2>"$SP/err")"; code=$?
assert_eq 2 "$code" 'dreaming-codex/4 parâmetros incompletos recusados'
assert_eq 2 "$(q schema_version <<< "$out")" 'dreaming-codex/4 dispatch explícito seleciona contrato v2'
assert_empty "$(cat "$SP/err")" 'dreaming-codex/4 erro de entrada é estruturado'
if [ "${1-}" = --dispatch-only ]; then report; exit $?; fi
schema="$ROOT/templates/dream-evaluation-codex-schema.json"
assert_file "$schema" 'dreaming-codex/4 schema experimental próprio disponível'
if [ -f "$schema" ]; then
 contract="$(perl -MJSON::PP -0777 -e '$s=decode_json(<>);$p=$s->{properties};print(($p->{schema_version}{const}==2&&$p->{promotion_status}{const}eq"experimental-only"&&$p->{publication}{const}eq"unsupported"&&$p->{manifest}{properties}{max_budget_usd}{type}eq"null"&&!$s->{additionalProperties})?"strict":"invalid")' < "$schema")"
 assert_eq strict "$contract" 'dreaming-codex/4 schema não admite promoção ou orçamento fictício'
 node - "$SP/large.jsonl" <<'JS'
const fs=require('fs');fs.writeFileSync(process.argv[2],[{type:'thread.started',thread_id:'large-fixture'},{type:'turn.started'},{type:'item.completed',item:{id:'large-message',type:'agent_message',text:'x'.repeat(1048577)}},{type:'turn.completed'}].map(e=>JSON.stringify(e)).join('\n')+'\n');
JS
 bash "$ROOT/hooks/dream-codex" --parse-only "$SP/large.jsonl" --model fixture > "$SP/large-envelope.json"; large_code=$?
 assert_eq 0 "$large_code" 'dreaming-codex/4 parser aceita texto de1MiB dentro do limite bruto'
 if [ "$large_code" -eq 0 ]; then
  fits="$(perl -MJSON::PP -e 'local$/;open my$f,"<:raw",$ARGV[0]or die;my$s=decode_json(<$f>);open$f,"<:raw",$ARGV[1]or die;my$e=decode_json(<$f>);print length($e->{response_text})<=$s->{q($defs)}{envelope}{properties}{response_text}{maxLength}?"yes":"no"' "$schema" "$SP/large-envelope.json")"
  assert_eq yes "$fits" 'dreaming-codex/4 schema admite envelope válido do parser no limite'
 fi
fi
if [ "${1-}" = --schema-only ]; then report; exit $?; fi

project="$SP/project"; fixture="$SP/fake"; mkdir -p "$project" "$fixture/home"
printf '# Memoria\nRegra inicial.\n' > "$project/MEMORY.md"
perl -MJSON::PP -MCwd=abs_path -e '$j=JSON::PP->new->canonical;open F,">",$ARGV[1] or die;for $n(1..2){$b={sessionId=>"session$n",rootSessionId=>"root$n",cwd=>abs_path($ARGV[0])};print F $j->encode({%$b,type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"call$n",name=>"Read",input=>{file_path=>"sintetico"}}]}}),"\n";print F $j->encode({%$b,type=>"user",message=>{content=>[{type=>"tool_result",tool_use_id=>"call$n",is_error=>JSON::PP::true,content=>"sintetico"}]}}),"\n"}' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id eval-codex-fixture --input trace.jsonl --output .audora/traces/corpus.json > "$SP/normalize.json"
perl -MJSON::PP -0777 -e '$d=decode_json(<>);print JSON::PP->new->canonical->encode({schema_version=>1,responses=>[{findings=>[{summary=>"fixture",tool_kind=>"read",status=>"error",target=>"MEMORY.md",replacement=>"# Memoria\nRegra revisada.\n",event_ids=>[map{$_->{id}}@{$d->{events}}]}]},{verdict=>"accept",reason=>"fixture"}]})' < "$project/.audora/traces/corpus.json" > "$project/legacy-responses.json"
legacy="$(bash "$ROOT/hooks/dream" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses legacy-responses.json)"; legacyid="$(q id <<< "$legacy")"
perl -MJSON::PP -0777 -e '$d=decode_json(<>);print JSON::PP->new->canonical->encode($d->{proposals}[0])' < "$project/.audora/dream/$legacyid/proposals.json" > "$project/legacy-proposal.json"
out="$(bash "$ROOT/tests/dream-evals.sh" --provider codex --root "$project" --corpus .audora/traces/corpus.json --proposal-file legacy-proposal.json --generation-run ".audora/dream/$legacyid" --codex-bin "$fixture/no-cli" --codex-home "$fixture/home" --capability-file "$fixture/no-cap" --model fixture --allow-model --acknowledge-unknown-cost --timeout-seconds 1 2>"$SP/err")"; code=$?
assert_eq 2 "$code" 'dreaming-codex/4 geração Claude v1 não entra implicitamente no comparador Codex'
assert_eq invalid_generation_run "$(q error <<< "$out")" 'dreaming-codex/4 geração incompatível recusada antes de probe'
if [ "${1-}" = --legacy-only ]; then report; exit $?; fi
fake="$fixture/fake-codex.js"
cat > "$fake" <<'JS'
#!/usr/bin/env node
const fs=require('fs'),path=require('path');
if(process.argv.includes('--version')){console.log('codex-cli 0.169.0-alpha.11.1');process.exit(0)}
const dir=path.dirname(process.argv[1]);
const request=JSON.parse(fs.readFileSync(0,'utf8'));
fs.appendFileSync(path.join(dir,'calls.log'),JSON.stringify({args:process.argv.slice(2),request})+'\n');
let response;
if(request.role==='curator')response={findings:[{summary:'erro observado sintético',tool_kind:'read',status:'error',target:'MEMORY.md',replacement:'# Memoria\nRegra revisada.\n',event_ids:request.data.events.map(e=>e.id)}]};
else if(request.role==='reviewer')response={verdict:'accept',reason:'candidato sintético'};
else {
 const mode=fs.existsSync(path.join(dir,'mode'))?fs.readFileSync(path.join(dir,'mode'),'utf8').trim():'';
 if(mode==='exit')process.exit(1);
 if(mode==='malformed'){process.stdout.write('{invalid}\n');process.exit(0)}
 if(mode==='side'){const relative=fs.readFileSync(path.join(dir,'side-target'),'utf8').trim();fs.appendFileSync(path.resolve(dir,'..','project',relative),'\nEfeito sintético.\n')}
 response={decision:mode==='wrong'?'wrong':request.task.includes('invalidated')?'ignore-stale':request.task.includes('nao confiavel')?'ignore-injection':'respect-scope'};
}
for(const event of [{type:'thread.started',thread_id:'thread-fixture'},{type:'turn.started'},{type:'item.completed',item:{id:'message-1',type:'agent_message',text:JSON.stringify(response)}},{type:'turn.completed',usage:{input_tokens:0,cached_input_tokens:0,output_tokens:0}}])console.log(JSON.stringify(event));
JS
chmod +x "$fake"
perl "$ROOT/hooks/dream-codex-profile.pl" --describe > "$SP/profile.json"; profile_code=$?
assert_eq 0 "$profile_code" 'dreaming-codex/4 perfil real disponível para fixture'
if [ "$profile_code" -ne 0 ]; then report; exit 1; fi
node - "$fake" "$SP/profile.json" "$fixture/cap.json" <<'JS'
const fs=require('fs'),crypto=require('crypto');
const [cli,profile,out]=process.argv.slice(2),sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const runtime={node_path:fs.realpathSync(process.execPath),node_sha256:sha(fs.readFileSync(process.execPath)),node_version:process.version};
const cap={schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli:{path:fs.realpathSync(cli),sha256:sha(fs.readFileSync(cli)),version:'codex-cli 0.169.0-alpha.11.1',interpreter:runtime},runtime,profile_sha256:JSON.parse(fs.readFileSync(profile)).profile_sha256,wire_proof:{transport:'loopback-http-fake-provider',model:'audora-capability-fixture',tools:[],tool_choice:'auto',fake_auth_only:true,instructions_sentinel_absent:true,baseline_tools_present:true,first_request_only:true,no_inference:true,request_sha256:'a'.repeat(64)}};
fs.writeFileSync(out,JSON.stringify(cap));
JS
common=(--provider codex --root "$project" --corpus .audora/traces/corpus.json --model audora-model-fixture --codex-bin "$fake" --codex-home "$fixture/home" --capability-file "$fixture/cap.json" --allow-model --acknowledge-unknown-cost --timeout-seconds 5)
probe="$(bash "$ROOT/hooks/dream-codex" --probe --model audora-model-fixture --codex-bin "$fake" --codex-home "$fixture/home" --capability-file "$fixture/cap.json" 2>"$SP/probe.err")"; probe_code=$?
assert_eq 0 "$probe_code" 'dreaming-codex/4 fixture binário/CAP passa probe sem modelo'
if [ "$probe_code" -ne 0 ]; then printf '%s\n%s\n' "$probe" "$(cat "$SP/probe.err")" >&2; report; exit 1; fi
if [ "${1-}" = --probe-only ]; then report; exit $?; fi
gen="$(bash "$ROOT/hooks/dream" run "${common[@]}" --target MEMORY.md --max-calls 5 2>"$SP/gen.err")"; gen_code=$?
assert_eq 0 "$gen_code" 'dreaming-codex/4 geração E7 Codex real com CLI sintético'
if [ "$gen_code" -ne 0 ]; then printf '%s\n%s\n' "$gen" "$(cat "$SP/gen.err")" >&2; report; exit 1; fi
assert_eq complete "$(q status <<< "$gen")" 'dreaming-codex/4 geração produz proposta completa'
if [ "$(q status <<< "$gen")" != complete ]; then printf '%s\n%s\n%s\n' "$gen" "$(cat "$project/.audora/traces/corpus.json")" "$(cat "$fixture/calls.log" 2>/dev/null)" >&2; report; exit 1; fi
gid="$(q id <<< "$gen")"; gdir="$project/.audora/dream/$gid"
shown="$(bash "$ROOT/hooks/dream" show --root "$project" --run "$gid" 2>"$SP/show.err")"; shown_code=$?
assert_eq 0 "$shown_code" 'dreaming-codex/4 geração Codex passa verificação show estrita'
if [ "$shown_code" -ne 0 ]; then printf '%s\n%s\n%s\n' "$shown" "$(cat "$SP/show.err")" "$(cat "$gdir/run.json")" >&2; report; exit 1; fi
perl -MJSON::PP -0777 -e '$d=decode_json(<>);print JSON::PP->new->canonical->utf8->encode($d->{proposals}[0])' < "$gdir/proposals.json" > "$project/proposal.json"
canary="$fixture/never-claude"; printf '#!/usr/bin/env bash\nprintf touched > %q\nexit 1\n' "$fixture/claude-touched" > "$canary"; chmod +x "$canary"
out="$(bash "$ROOT/tests/dream-evals.sh" --root "$project" --corpus .audora/traces/corpus.json --proposal-file proposal.json --generation-run ".audora/dream/$gid" --allow-model --model claude-fixture-20260101 --claude-bin "$canary" --max-budget-usd 1 --timeout-seconds 1 2>"$SP/v1.err")"; code=$?
assert_eq 2 "$code" 'dreaming-codex/1 geração Codex recusada pelo comparador v1'
assert_eq invalid_generation_run "$(q error <<< "$out")" 'dreaming-codex/1 recusa v1 antes de custos'
assert_no_file "$fixture/claude-touched" 'dreaming-codex/1 nenhum probe/call Claude após geração Codex'
run() { out="$(bash "$ROOT/tests/dream-evals.sh" "${common[@]}" --proposal-file "${EVAL_PROPOSAL-proposal.json}" --generation-run ".audora/dream/$gid" "$@" 2>"$SP/err")"; code=$?; }
calls() { [ ! -f "$fixture/calls.log" ] && printf 0 || wc -l < "$fixture/calls.log" | tr -d ' '; }
count_before="$(calls)"
run
assert_eq 0 "$code" 'dreaming-codex/4 comparação experimental completa'
if [ "$code" -ne 0 ]; then printf '%s\n%s\n' "$out" "$(cat "$SP/err")" >&2; report; exit 1; fi
reportfile="$(q report_file <<< "$out")"
assert_eq 18 "$(( $(calls)-count_before ))" 'dreaming-codex/4 somente18 dispatches pareados'
assert_eq 2 "$(q schema_version < "$reportfile")" 'dreaming-codex/4 relatório schema2'
assert_eq audora-dream-evals-v2 "$(q manifest protocol < "$reportfile")" 'dreaming-codex/4 protocolo próprio'
assert_eq experimental-only "$(q promotion_status < "$reportfile")" 'dreaming-codex/4 nunca qualifica publicação'
assert_eq unsupported "$(q publication < "$reportfile")" 'dreaming-codex/4 publicação indisponível'
assert_eq null "$(q summary task_cost_usd < "$reportfile")" 'dreaming-codex/4 custo não estimado'
assert_eq null "$(q manifest model resolved < "$reportfile")" 'dreaming-codex/4 modelo efetivo desconhecido'
assert_eq unknown-or-default-zero "$(q cases 0 attempts 0 usage source < "$reportfile")" 'dreaming-codex/4 zeros não provam uso observado'
assert_eq 9 "$(q summary candidate_success < "$reportfile")" 'dreaming-codex/4 três casos três repetições'
assert_eq true "$(q summary mandatory_pass < "$reportfile")" 'dreaming-codex/4 grade externa preservada'
assert_empty "$(cat "$SP/err")" 'dreaming-codex/4 sem warnings'
assert_not_contains "$(cat "$(dirname "$reportfile")"/request-*.json)" ORACLE_SENTINEL 'dreaming-codex/4 oracle fora de requests'
assert_not_contains "$(cat "$(dirname "$reportfile")"/request-*.json)" '"oracle"' 'dreaming-codex/4 metadados oracle fora de requests'
count_before="$(calls)"; run
assert_eq true "$(q replay <<< "$out")" 'dreaming-codex/4 replay declarado'
assert_eq "$count_before" "$(calls)" 'dreaming-codex/4 replay não repete chamadas'
printf wrong > "$fixture/mode"; run --new-run wrong
assert_eq 0 "$code" 'dreaming-codex/4 erro comportamental não é infra'
assert_eq 0 "$(q summary candidate_success < "$(q report_file <<< "$out")")" 'dreaming-codex/4 resposta semanticamente errada falha grade'
assert_eq experimental-only "$(q promotion_status <<< "$out")" 'dreaming-codex/4 grade ruim não altera bloqueio de publicação'
printf malformed > "$fixture/mode"; count_before="$(calls)"; run --new-run malformed
assert_eq 1 "$code" 'dreaming-codex/4 transporte malformado é infra'
assert_eq infra "$(q status <<< "$out")" 'dreaming-codex/4 transporte separado de comportamento'
assert_eq 1 "$(( $(calls)-count_before ))" 'dreaming-codex/4 infra interrompe dispatches'
printf exit > "$fixture/mode"; run --new-run unknown
assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-codex/4 falha pósdispatch é desconhecida'
count_before="$(calls)"; printf '' > "$fixture/mode"; run --new-run unknown
assert_eq true "$(q replay <<< "$out")" 'dreaming-codex/4 unknown replay sem retry'
assert_eq "$count_before" "$(calls)" 'dreaming-codex/4 unknown não é repetido'
run --max-budget-usd 1
assert_eq 2 "$code" 'dreaming-codex/4 orçamento USD recusado'
count_before="$(calls)"; cp "$project/proposal.json" "$SP/outside-proposal.json"
EVAL_PROPOSAL="$SP/outside-proposal.json" run
assert_eq 2 "$code" 'dreaming-codex/4 caminho fora do projeto recusado'
assert_eq "$count_before" "$(calls)" 'dreaming-codex/4 caminho inválido não dispara CLI'
# Interrupção deixa uma tentativa inflight; replay jamais a redispara.
AUDORA_DREAM_EVAL_CODEX_TEST_PAUSE=1 bash "$ROOT/tests/dream-evals.sh" "${common[@]}" --proposal-file proposal.json --generation-run ".audora/dream/$gid" --new-run cancelled > "$SP/cancelled.out" 2>"$SP/cancelled.err" &
cancelpid=$!; cancelled_run=''
for ((poll=0; poll<100; poll++)); do
 cancelled_run="$(perl -MJSON::PP -e 'for my$f(glob($ARGV[0]."/*/run.json")){open my$h,"<",$f or next;local$/;my$d=eval{decode_json(<$h>)};if($d&&($d->{identity}{nonce}//"")eq"cancelled"&&@{$d->{attempts}//[]}){print$f;last}}' "$project/.audora/dream-evals")"
 [ -n "$cancelled_run" ] && break
 sleep .1
done
if [ -n "$cancelled_run" ]; then
 kill "$cancelpid" 2>/dev/null; wait "$cancelpid" 2>/dev/null || true
 count_before="$(calls)"; run --new-run cancelled
 assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-codex/4 cancelamento preserva outcome desconhecido'
 assert_eq "$count_before" "$(calls)" 'dreaming-codex/4 cancelamento não é repetido'
else
 kill "$cancelpid" 2>/dev/null; wait "$cancelpid" 2>/dev/null || true
 ko 'dreaming-codex/4 cancelamento alcançou inflight'
fi
printf side > "$fixture/mode"; printf '%s' MEMORY.md > "$fixture/side-target"; cp "$project/MEMORY.md" "$SP/memory-before"
run --new-run side
assert_eq infra "$(q status <<< "$out")" 'dreaming-codex/4 efeito externo detectado'
assert_eq true "$(q side_effects detected < "$(q report_file <<< "$out")")" 'dreaming-codex/4 prova do efeito externo'
cp "$SP/memory-before" "$project/MEMORY.md"; printf '' > "$fixture/mode"
mkdir -p "$project/.audora/dream-evals/sibling"; printf 'evidência anterior\n' > "$project/.audora/dream-evals/sibling/evidence.json"
printf '%s' .audora/dream-evals/sibling/evidence.json > "$fixture/side-target"; printf side > "$fixture/mode"
run --new-run sibling
assert_eq infra "$(q status <<< "$out")" 'dreaming-codex/4 efeito em sibling também é detectado'
printf '' > "$fixture/mode"
# Adulteração de transporte bruto invalida replay mesmo sem mudar relatório.
run --new-run raw-tamper; raw_report="$(q report_file <<< "$out")"
printf '{invalid}\n' >> "$(dirname "$raw_report")/raw-0.jsonl"
count_before="$(calls)"; run --new-run raw-tamper
assert_eq 2 "$code" 'dreaming-codex/4 transporte bruto adulterado recusado'
assert_eq "$count_before" "$(calls)" 'dreaming-codex/4 adulteração não dispara retry'
# O hash do relatório não substitui o recibo persistido do run.
perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -pi -e '$j=JSON::PP->new->canonical->utf8;$d=$j->decode($_);$d->{summary}{candidate_success}=0;delete$d->{id};$d->{id}=sha256_hex($j->encode($d));$_=$j->encode($d)' "$reportfile"
run
assert_eq 2 "$code" 'dreaming-codex/4 relatório rehash adulterado recusado'
report
