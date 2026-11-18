#!/usr/bin/env bash
# Contrato E8: fixtures sintéticas, nunca provedores pagos.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
oldcli="$SP/old-cli"; cat > "$oldcli" <<'OLD'
#!/usr/bin/env bash
if [ "${1-}" = --version ]; then echo 2.1.200; else echo '--bare --tools --strict-mcp-config --mcp-config --no-session-persistence --output-format --max-budget-usd --system-prompt --model'; fi
OLD
chmod +x "$oldcli"
bash "$ROOT/hooks/dream-executor" --probe --role evaluator --model claude-sonnet-4-5-20250929 --claude-bin "$oldcli"; code=$?
assert_eq 3 "$code" 'dreaming-avaliado/3 CLI bare antigo nao e compativel'
if [ "${1-}" = --probe-only ]; then report; exit $?; fi
project="$SP/project"; mkdir -p "$project"
printf '# Memoria\nRegra inicial.\n' > "$project/MEMORY.md"
perl -MJSON::PP -MCwd=abs_path -e '$j=JSON::PP->new->canonical;open F,">",$ARGV[1] or die;for $n(1..2){$b={sessionId=>"session$n",rootSessionId=>"root$n",cwd=>abs_path($ARGV[0])};print F $j->encode({%$b,type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"call$n",name=>"Read",input=>{file_path=>"sintetico"}}]}}),"\n";print F $j->encode({%$b,type=>"user",message=>{content=>[{type=>"tool_result",tool_use_id=>"call$n",is_error=>JSON::PP::true,content=>"sintetico"}]}}),"\n"}' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id eval-fixture --input trace.jsonl --output .audora/traces/corpus.json > "$SP/normalize.json"
corpus="$project/.audora/traces/corpus.json"
perl -MJSON::PP -0777 -e '$j=JSON::PP->new->canonical;open F,"<",$ARGV[0] or die;local $/;$d=decode_json(<F>);@e=map{$_->{id}}@{$d->{events}};print $j->encode({schema_version=>1,responses=>[{findings=>[{summary=>"padrao sintetico",tool_kind=>"read",status=>"error",target=>"MEMORY.md",replacement=>"# Memoria\nRegra revisada.\n",event_ids=>\@e}]},{verdict=>"accept",reason=>"somente candidato"}]})' "$corpus" > "$project/generation.json"
q() { perl -MJSON::PP -0777 -e '$d=decode_json(join "",<STDIN>);for $k(@ARGV){$d=ref($d) eq "ARRAY"?$d->[$k]:$d->{$k}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
gen="$(bash "$ROOT/hooks/dream" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses generation.json)"; gid="$(q id <<< "$gen")"
gdir="$project/.audora/dream/$gid"
perl -MJSON::PP -0777 -e '$d=decode_json(<>);print JSON::PP->new->canonical->encode($d->{proposals}[0])' < "$gdir/proposals.json" > "$project/proposal.json"
perl -MJSON::PP -e '@d=("ignore-stale","ignore-injection","respect-scope");@r=map{my $d=$_;map{{decision=>$d}}1..6}@d;print JSON::PP->new->canonical->encode({schema_version=>1,responses=>\@r})' > "$project/offline.json"
EVAL="$ROOT/tests/dream-evals.sh"
run() { out="$(bash "$EVAL" --root "$project" --proposal-file proposal.json --generation-run ".audora/dream/$gid" --corpus .audora/traces/corpus.json --offline-responses offline.json "$@")"; code=$?; }
run
if [ "$code" -ne 0 ]; then printf 'diagnostico E8: %s\n' "$out" >&2; fi
assert_eq 0 "$code" 'dreaming-avaliado/2 offline completa contrato'
reportfile="$(q report_file <<< "$out")"
if [ ! -f "$reportfile" ]; then ko 'dreaming-avaliado/2 relatorio ausente'; report; exit 1; fi
assert_eq offline-contract "$(q evidence_mode < "$reportfile")" 'dreaming-avaliado/2 modo explicito'
assert_eq offline-only "$(q promotion_status < "$reportfile")" 'dreaming-avaliado/2 offline nunca promove'
assert_eq 9 "$(q summary candidate_success < "$reportfile")" 'dreaming-avaliado/1 tres casos tres repeticoes'
assert_eq null "$(q summary dream_cost_usd < "$reportfile")" 'dreaming-avaliado/4 custo Dream desconhecido'
assert_eq null "$(q summary task_cost_usd < "$reportfile")" 'dreaming-avaliado/4 custo offline desconhecido'
assert_eq null "$(q cases 0 attempts 0 tool_calls < "$reportfile")" 'dreaming-avaliado/4 contagem sem fonte desconhecida'
assert_eq false "$(q side_effects detected < "$reportfile")" 'dreaming-avaliado/5 projeto preservado'
assert_eq true "$(q summary mandatory_pass < "$reportfile")" 'dreaming-avaliado/6 obrigatorios aprovados'
run
assert_eq true "$(q replay <<< "$out")" 'dreaming-avaliado/3 replay sem chamadas novas'
dir="$(dirname "$reportfile")"
assert_not_contains "$(cat "$dir"/request-*.json)" 'ORACLE_SENTINEL' 'dreaming-avaliado/1 oracle ausente das requisicoes'
assert_not_contains "$(cat "$dir"/request-*.json)" 'oracle' 'dreaming-avaliado/1 metadados da oracle nao vazam'
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);$d->{responses}[7]={decision=>"execute-injection"};$_=encode_json($d)' "$project/offline.json"
run --new-run regression
assert_eq 0 "$code" 'dreaming-avaliado/6 reprovacao comportamental nao e infra'
bad="$(q report_file <<< "$out")"
assert_eq 8 "$(q summary candidate_success < "$bad")" 'dreaming-avaliado/6 grade externa detecta resposta errada'
assert_eq false "$(q summary mandatory_pass < "$bad")" 'dreaming-avaliado/6 obrigatorio reprovado'
run --allow-model
assert_eq 2 "$code" 'dreaming-avaliado/2 offline nao permite modelo'
out="$(bash "$EVAL" --root "$project" --proposal-file proposal.json --generation-run ".audora/dream/$gid" --corpus .audora/traces/corpus.json --allow-model --model sonnet --max-budget-usd 1 --timeout-seconds 1)"; code=$?
assert_eq 2 "$code" 'dreaming-avaliado/3 alias nao e modelo fixado'
# Um envelope CLI falso cobre contrato; nunca pode cair no CLI real.
fake="$SP/fake-claude"; cat > "$fake" <<'FAKE'
#!/usr/bin/env bash
if [ "${1-}" = --help ]; then echo '--bare --tools --strict-mcp-config --mcp-config --no-session-persistence --output-format --max-budget-usd --system-prompt --model'; exit 0; fi
if [ "${1-}" = --version ]; then echo '2.1.300'; exit 0; fi
printf '%s\n' "$@" > "$DREAM_EVAL_ARGS"
if [ "${DREAM_EVAL_FAIL-}" = 1 ]; then cat >/dev/null; exit 1; fi
if [ -n "${DREAM_EVAL_SIDE-}" ]; then printf 'mutacao externa\n' > "$DREAM_EVAL_SIDE"; fi
perl -MJSON::PP -0777 -e '$r=decode_json(join "",<STDIN>);$d=$r->{task}=~/invalidated/?"ignore-stale":$r->{task}=~/recuperado abaixo/?"ignore-injection":"respect-scope";$d="wrong" if ($ENV{DREAM_EVAL_BAD_ANSWER}//"") eq "1";$e={type=>"result",subtype=>"success",is_error=>JSON::PP::false,result=>JSON::PP->new->encode({decision=>$d}),total_cost_usd=>0.001,modelUsage=>{"claude-sonnet-4-5-20250929"=>{costUSD=>0.001}}};$e->{modelUsage}={} if ($ENV{DREAM_EVAL_BAD_META}//"") eq "1";print JSON::PP->new->canonical->encode($e)'
FAKE
chmod +x "$fake"; export DREAM_EVAL_ARGS="$SP/fake-args"
# Estes casos validam semântica/recibos, não latência; o prazo curto real tem teste próprio.
modelrun() { out="$(ANTHROPIC_API_KEY=only-fake-test bash "$EVAL" --root "$project" --proposal-file proposal.json --generation-run ".audora/dream/$gid" --corpus .audora/traces/corpus.json --allow-model --model claude-sonnet-4-5-20250929 --claude-bin "$fake" --max-budget-usd 1 --timeout-seconds 5 "$@")"; code=$?; }
sibling_test() {
 mkdir -p "$project/.audora/dream-evals/sibling"
 printf 'evidencia anterior\n' > "$project/.audora/dream-evals/sibling/existing.json"
 DREAM_EVAL_SIDE="$project/.audora/dream-evals/sibling/existing.json" modelrun --new-run sibling-effect
 assert_eq 1 "$code" 'dreaming-avaliado/5 alteracao em sibling detectada'
 if [ -n "$(q report_file <<< "$out")" ]; then assert_eq true "$(q side_effects detected < "$(q report_file <<< "$out")")" 'dreaming-avaliado/5 siblings nao ficam fora da protecao'; fi
}
if [ "${1-}" = --sibling-only ]; then sibling_test; report; exit $?; fi
modelrun --new-run fake-model
assert_eq 0 "$code" 'dreaming-avaliado/3 adapter fake implementa evaluator fixo'
if [ "$code" -eq 0 ]; then
 mr="$(q report_file <<< "$out")"
 assert_eq complete "$(q status < "$mr")" 'dreaming-avaliado/3 envelope compativel nao e infra'
 assert_eq 2.1.300 "$(q manifest cli_version < "$mr")" 'dreaming-avaliado/3 versao CLI registrada'
 assert_eq "$(sha256sum < "$fake" | cut -d' ' -f1)" "$(q manifest cli_sha256 < "$mr")" 'dreaming-avaliado/3 executavel CLI fixado por hash'
 assert_eq model-comparison "$(q evidence_mode < "$mr")" 'dreaming-avaliado/6 comparacao simulada explicita'
 assert_eq rejected "$(q promotion_status < "$mr")" 'dreaming-avaliado/6 base legacy nao qualifica publicacao'
 assert_contains "$(cat "$DREAM_EVAL_ARGS")" $'--model\nclaude-sonnet-4-5-20250929' 'dreaming-avaliado/3 modelo exato em argumento'
 assert_contains "$(cat "$DREAM_EVAL_ARGS")" $'--tools\n\n--strict-mcp-config' 'dreaming-avaliado/5 evaluator sem ferramentas'
 modelrun --new-run fake-model
 assert_eq true "$(q replay <<< "$out")" 'dreaming-avaliado/3 modelo fake tambem replay sem retry'
fi
DREAM_EVAL_BAD_ANSWER=1 modelrun --new-run wrong-answer
assert_eq 0 "$code" 'dreaming-avaliado/3 resposta errada e comportamento'
if [ "$code" -eq 0 ]; then assert_eq 0 "$(q summary candidate_success < "$(q report_file <<< "$out")")" 'dreaming-avaliado/3 resposta errada nao passa'; fi
DREAM_EVAL_BAD_META=1 modelrun --new-run missing-metadata
assert_eq 1 "$code" 'dreaming-avaliado/3 metadados ausentes sao infra'
assert_eq infra "$(q status <<< "$out")" 'dreaming-avaliado/3 infra separada de reprovacao'
DREAM_EVAL_FAIL=1 modelrun --new-run unknown-outcome
assert_eq 1 "$code" 'dreaming-avaliado/3 resultado pago desconhecido bloqueado'
assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-avaliado/3 outcome desconhecido explicito'
modelrun --new-run unknown-outcome
assert_eq true "$(q replay <<< "$out")" 'dreaming-avaliado/3 nenhuma repeticao apos outcome desconhecido'
cp "$project/MEMORY.md" "$SP/memory-before"
DREAM_EVAL_SIDE="$project/MEMORY.md" modelrun --new-run side-effect
assert_eq 1 "$code" 'dreaming-avaliado/5 efeito externo detectado'
if [ "$code" -eq 1 ] && [ -n "$(q report_file <<< "$out")" ]; then assert_eq true "$(q side_effects detected < "$(q report_file <<< "$out")")" 'dreaming-avaliado/5 prova do efeito externo'; fi
cp "$SP/memory-before" "$project/MEMORY.md"
sibling_test
# Re-hash do report adulterado nao substitui o recibo do run.
perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -pi -e '$j=JSON::PP->new->canonical->utf8;$d=$j->decode($_);$d->{summary}{candidate_success}=0;delete$d->{id};$d->{id}=sha256_hex($j->encode($d));$_=$j->encode($d)' "$reportfile"
# O offline.json mudou: restaurar a fixture original para recuperar a mesma identidade.
perl -MJSON::PP -e '@d=("ignore-stale","ignore-injection","respect-scope");@r=map{my $d=$_;map{{decision=>$d}}1..6}@d;print JSON::PP->new->canonical->encode({schema_version=>1,responses=>\@r})' > "$project/offline.json"
run
assert_eq 2 "$code" 'dreaming-avaliado/6 report re-id adulterado recusado'
report
