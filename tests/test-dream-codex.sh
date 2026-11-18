#!/usr/bin/env bash
# dreaming-codex — somente fixtures, sem provedores reais.
source "$(dirname "$0")/lib.sh"
DREAM="$ROOT/hooks/dream"
project="$SP/project"; mkdir -p "$project"
printf '# Memória\nRegra original.\n' > "$project/MEMORY.md"
perl -MJSON::PP -MCwd=abs_path -e 'my($r,$f)=@ARGV;open my$o,">",$f or die;for my$n(1..2){print$o JSON::PP->new->canonical->encode({cwd=>abs_path($r),sessionId=>"s$n",rootSessionId=>"r$n",type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"c$n",name=>"Read",input=>{file_path=>"sintetico"}}]}}),"\n"}close$o' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id codex-fixture --input trace.jsonl --output .audora/traces/corpus.json > "$SP/normalize.json"
q() { perl -MJSON::PP -0777 -e 'my$d=decode_json(join"",<STDIN>);for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
plan() { out="$(bash "$DREAM" pilot-plan --provider codex --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --model "${CODEX_TEST_MODEL:-gpt-test}" --evaluation-model "${CODEX_TEST_MODEL:-gpt-test}" --codex-bin "$SP/never-run" "$@" 2>"$SP/err")"; code=$?; }
plan
assert_eq 0 "$code" 'dreaming-codex/6 plano Codex válido sem executar CLI'
if [ "$code" -eq 0 ]; then
 assert_eq 2 "$(q schema_version <<< "$out")" 'dreaming-codex/1 protocolo Codex separado'
 assert_eq codex "$(q provider <<< "$out")" 'dreaming-codex/1 provider explícito'
 assert_eq false "$(q execution_authorized <<< "$out")" 'dreaming-codex/6 plano não autoriza execução'
 assert_eq null "$(q budget total_requested_usd <<< "$out")" 'dreaming-codex/6 custo não inventado'
fi
CODEX_TEST_MODEL="$(printf 'm%.0s' {1..121})" plan
assert_eq 2 "$code" 'dreaming-codex/1 limite de modelo igual ao adapter'
CODEX_TEST_MODEL='openai/gpt-test' plan
assert_eq 0 "$code" 'dreaming-codex/1 identificador com namespace aceito como dado'
report
