#!/usr/bin/env bash
# dreaming-propostas — só fixtures sintéticas e executor offline.
source "$(dirname "$0")/lib.sh"
DREAM="$ROOT/hooks/dream"
assert_file "$DREAM" 'dreaming-propostas/1 orquestrador existe'
if [ ! -f "$DREAM" ]; then report; exit 1; fi
q() { perl -MJSON::PP -0777 -e 'my $d=decode_json(join "",<STDIN>);for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
project="$SP/projeto"; mkdir -p "$project/logs"
printf 'memória original\n' > "$project/MEMORY.md"
# Corpus nasce do normalizador real, nunca de envelope inventado pelo teste.
perl -MJSON::PP -MCwd=abs_path -e '
 my($root,$file)=@ARGV;my$j=JSON::PP->new->canonical->utf8;open my$f,">:raw",$file or die$!;
 for my$i(1..6){my$status=($i==3||$i==6)?0:1;my$rootid=$i==4?"root1":$i==5?undef:$i==6?"root3":"root$i";my$base={sessionId=>"session$i",cwd=>abs_path($root)};$base->{rootSessionId}=$rootid if defined$rootid;
 print$f $j->encode({%$base,type=>"assistant",message=>{id=>"m$i",content=>[{type=>"tool_use",id=>"call$i",name=>"Read",input=>{file_path=>"CANARY-ARG"}}]}}),"\n";
 print$f $j->encode({%$base,type=>"user",message=>{content=>[{type=>"tool_result",tool_use_id=>"call$i",content=>"CANARY-RESULT",is_error=>$status?JSON::PP::true:JSON::PP::false}]}}),"\n";
 } close$f;
' "$project" "$project/logs/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --project-id p1 --harness claude --input logs/trace.jsonl --output .audora/traces/corpus.json > "$SP/normalize.json"
assert_eq 0 "$?" 'dreaming-propostas/1 corpus E6 real aceito'
corpus="$project/.audora/traces/corpus.json"; responses="$project/responses.json"
perl -MJSON::PP -0777 -e '
 my$d=decode_json(<>);my@e=grep{$_->{status}eq"error"&&$_->{root_session_id}ne"unknown"}@{$d->{events}};
 print JSON::PP->new->canonical->encode({schema_version=>1,responses=>[{findings=>[{summary=>"Erros de leitura observados, sem causa inferida",tool_kind=>"read",status=>"error",target=>"MEMORY.md",replacement=>"Proposta não confiável\n",event_ids=>[map{$_->{id}}@e]}]},{verdict=>"accept",reason=>"Revisar humano; evidência observacional"}]}),"\n";
' "$corpus" > "$responses"
cp "$responses" "$project/good-responses.json"
run() { out="$(bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls "${DREAM_CALLS:-5}" --timeout-seconds 1 --max-budget-usd 1 --offline-responses responses.json "$@" 2>"$SP/err")"; code=$?; err="$(cat "$SP/err")"; }
before="$(sha256sum < "$project/MEMORY.md")"; input_before="$(sha256sum < "$corpus")"
run
assert_eq 0 "$code" 'dreaming-propostas/4 ciclo completo offline'
assert_empty "$err" 'dreaming-propostas/1 sem warnings'
id="$(q id <<< "$out")"; dir="$project/.audora/dream/$id"
assert_eq complete "$(q status <<< "$out")" 'dreaming-propostas/4 concluído'
assert_eq 2 "$(q calls <<< "$out")" 'dreaming-propostas/2 curador e revisor separados'
assert_eq 1 "$(q proposals <<< "$out")" 'dreaming-propostas/4 proposta gerada'
assert_file "$dir/proposals.json" 'dreaming-propostas/4 proposta revisável persistida'
p="$(cat "$dir/proposals.json")"
assert_eq 2 "$(q proposals 0 finding prevalence support_root_count <<< "$p")" 'dreaming-propostas/3 subagente mesma raiz não infla suporte'
assert_eq 3 "$(q proposals 0 finding prevalence eligible_root_count <<< "$p")" 'dreaming-propostas/3 denominador da janela elegível'
assert_eq 2 "$(q proposals 0 finding counterexample_ids <<< "$p" | perl -MJSON::PP -0777 -ne 'print scalar @{decode_json($_)}')" 'dreaming-propostas/3 evidências dos contraexemplos preservadas'
assert_eq 1 "$(q proposals 0 finding counterexample_root_count <<< "$p")" 'dreaming-propostas/3 contraexemplos por raiz distinta'
assert_eq candidate "$(q proposals 0 status <<< "$p")" 'dreaming-propostas/4 candidato exige humano'
assert_contains "$p" 'human_approval_required' 'dreaming-propostas/4 sem aprovação humana inventada'
assert_contains "$p" '--- a/MEMORY.md' 'dreaming-propostas/4 diff explícito'
assert_contains "$p" 'base_revision' 'dreaming-propostas/4 revisão base explícita'
assert_eq unsupported "$(q proposals 0 publication <<< "$p")" 'dreaming-propostas/4 publicação indisponível'
assert_eq curator "$(q role < "$dir/request-0.json")" 'dreaming-propostas/2 papel curador'
assert_eq reviewer "$(q role < "$dir/request-1.json")" 'dreaming-propostas/2 papel revisor'
assert_eq untrusted "$(q data_trust < "$dir/request-0.json")" 'dreaming-propostas/2 dados nunca instruções'
assert_eq "$before" "$(sha256sum < "$project/MEMORY.md")" 'dreaming-propostas/4 memória intacta'
assert_eq "$input_before" "$(sha256sum < "$corpus")" 'dreaming-propostas/6 ingestão intacta'
# ID deve identificar o conteúdo final, inclusive conflito entre candidatos.
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);my$f={%{$d->{responses}[0]{findings}[0]}};$f->{replacement}="outra proposta";push@{$d->{responses}[0]{findings}},$f;$_=encode_json($d)' "$responses"
run --new-run conflict
conflict_id="$(q id <<< "$out")"
conflict="$project/.audora/dream/$conflict_id/proposals.json"
assert_eq conflict "$(q proposals 0 status < "$conflict")" 'dreaming-propostas/4 conflito explícito'
actual_ids="$(perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e 'my$j=JSON::PP->new->canonical->utf8;my$d=$j->decode(<>);for my$p(@{$d->{proposals}}){my$id=delete$p->{id};print $id eq sha256_hex($j->encode($p))?"ok\n":"bad\n"}' "$conflict")"
assert_eq $'ok\nok' "$actual_ids" 'dreaming-propostas/4 digest identifica proposta final'
cp "$project/good-responses.json" "$responses"
# Referências devem resolver fonte e linha no manifesto E6.
cp "$corpus" "$project/good-corpus.json"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);$d->{events}[0]{evidence}[0]{source_id}="0"x64;$_=encode_json($d)' "$corpus"
run --new-run bad-source
assert_eq 2 "$code" 'dreaming-propostas/3 fonte de evidência inexistente recusada'
cp "$project/good-corpus.json" "$corpus"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);$d->{events}[0]{project_id}="0"x64;$_=encode_json($d)' "$corpus"
run --new-run bad-project
assert_eq 2 "$code" 'dreaming-propostas/1 evento de outro projeto recusado'
cp "$project/good-corpus.json" "$corpus"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);$d->{events}[0]{evidence}[0]{line}=1000001;$_=encode_json($d)' "$corpus"
run --new-run bad-line
assert_eq 2 "$code" 'dreaming-propostas/3 linha inexistente recusada'
cp "$project/good-corpus.json" "$corpus"
# Duas raízes citadas em shards separados devem produzir uma única proposta.
perl -MJSON::PP -MCwd=abs_path -e 'my($r,$p)=@ARGV;my$j=JSON::PP->new->canonical->utf8;open my$f,">:raw",$p or die$!;for my$i(1..21){print$f $j->encode({type=>"assistant",cwd=>abs_path($r),sessionId=>"s$i",rootSessionId=>"r$i",message=>{content=>[{type=>"tool_use",id=>"c$i",name=>"Read",input=>{}}]}}),"\n"}close$f' "$project" "$project/logs/shards.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --project-id p1 --harness claude --input logs/shards.jsonl --output .audora/traces/corpus.json > "$SP/shard-normalize.json"
perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);my@e=sort{$a->{id}cmp$b->{id}}@{$d->{events}};my@r;for my$i(0,20){push@r,{findings=>[{summary=>"Observação entre sessões",tool_kind=>"read",status=>"unknown",target=>"MEMORY.md",replacement=>"mesmo patch",event_ids=>[$e[$i]{id}]}]}}push@r,{verdict=>"accept",reason=>"Revisão independente"};print encode_json({schema_version=>1,responses=>\@r}),"\n"' "$corpus" > "$responses"
run --new-run shards
assert_eq 0 "$code" 'dreaming-propostas/3 lote multishard completo'
sharded_id="$(q id <<< "$out")"; sharded="$project/.audora/dream/$sharded_id/proposals.json"
assert_eq 1 "$(q proposals <<< "$out")" 'dreaming-propostas/3 consolida patch igual entre shards'
assert_eq 2 "$(q proposals 0 finding prevalence support_root_count < "$sharded")" 'dreaming-propostas/3 união de raízes entre shards'
assert_eq 21 "$(q proposals 0 finding prevalence eligible_root_count < "$sharded")" 'dreaming-propostas/3 denominador da janela multishard'
cp "$project/good-corpus.json" "$corpus"; cp "$project/good-responses.json" "$responses"
run
assert_eq 0 "$code" 'dreaming-propostas/6 replay sem nova chamada'
assert_eq true "$(q replay <<< "$out")" 'dreaming-propostas/6 replay declarado'
assert_eq "$id" "$(q id <<< "$out")" 'dreaming-propostas/6 ID estável'
cp "$dir/response-0.json" "$SP/response-original.json"
printf '{"findings":[],"extra":"alterado"}\n' > "$dir/response-0.json"
run
assert_eq 2 "$code" 'dreaming-propostas/6 replay não apresenta resultado adulterado como concluído'
cp "$SP/response-original.json" "$dir/response-0.json"
cp "$dir/run.json" "$SP/run-original.json"; rm "$dir/run.json"
run
assert_eq 1 "$code" 'dreaming-propostas/7 marcador ausente com artefatos não dispara chamada'
assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-propostas/7 artefatos órfãos exigem conciliação'
cp "$SP/run-original.json" "$dir/run.json"
if command -v cygpath >/dev/null 2>&1; then
  out="$(bash "$DREAM" run --root "$(cygpath -w "$project")" --corpus "$(cygpath -w "$corpus")" --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses "$(cygpath -w "$responses")" --new-run native)"; code=$?
  assert_eq 0 "$code" "dreaming-propostas/1 paths Windows nativos ($out)"
fi
DREAM_CALLS=1 run --new-run limited
assert_eq 1 "$code" 'dreaming-propostas/5 falta orçamento para reviewer parcial'
assert_eq partial "$(q status <<< "$out")" 'dreaming-propostas/5 parcial explícito'
limited="$(q id <<< "$out")"
assert_eq inconclusive "$(q proposals 0 status < "$project/.audora/dream/$limited/proposals.json")" 'dreaming-propostas/5 sem revisor nunca candidato'
run --new-run authorized
assert_eq 0 "$code" 'dreaming-propostas/6 nova autorização explícita'
assert_eq 2 "$(q calls <<< "$out")" 'dreaming-propostas/6 novo run chama dois papéis'
# Citação inventada é recusada sem escrever memória.
cp "$responses" "$project/good-responses.json"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);$d->{responses}[0]{findings}[0]{event_ids}=["0"x64];$_=encode_json($d)' "$responses"
run --new-run bad-evidence
assert_eq 1 "$code" 'dreaming-propostas/3 evidência inexistente parcial'
assert_eq 0 "$(q proposals <<< "$out")" 'dreaming-propostas/3 sem proposta suportada inventada'
cp "$project/good-responses.json" "$responses"
# Interrompido após inflight: replay não chama nem presume resultado.
AUDORA_DREAM_TEST_PAUSE=1 bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses responses.json --new-run crash > "$SP/crash.out" 2>"$SP/crash.err" &
pid=$!
found=''
for _ in $(seq 1 100); do
  found="$(find "$project/.audora/dream" -name run.json -exec grep -l '"nonce":"crash"' {} \; 2>/dev/null)"
  [ -n "$found" ] && grep -q '"state":"inflight"' "$found" && break
  sleep 0.05
done
if [ -n "$found" ] && grep -q '"state":"inflight"' "$found"; then
  kill -9 "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true
  run --new-run crash
  assert_eq 1 "$code" 'dreaming-propostas/7 replay de crash bloqueia'
  assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-propostas/7 outcome desconhecido explícito'
  assert_eq 1 "$(q calls <<< "$out")" 'dreaming-propostas/7 nenhuma chamada repetida'
else
  kill -9 "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true
  ko 'dreaming-propostas/7 fixture crash não alcançou inflight'
fi
# Timeout offline preserva marcador e não repete automaticamente.
printf '{"schema_version":1,"responses":[{"offline_delay_seconds":2,"response":{"findings":[]}}]}\n' > "$responses"
run --new-run timeout
assert_eq 1 "$code" 'dreaming-propostas/5 prazo excedido parcial'
assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-propostas/7 timeout não presume resultado'
run --new-run timeout
assert_eq true "$(q replay <<< "$out")" 'dreaming-propostas/7 timeout não gera retry'
cp "$project/good-responses.json" "$responses"
# Entradas fora da allowlist/raiz e ausência de autorização real.
out="$(bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target ../private.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses responses.json)"; code=$?
assert_eq 2 "$code" 'dreaming-propostas/1 traversal recusado'
out="$(bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1)"; code=$?
assert_eq 2 "$code" 'dreaming-propostas/8 modelo não autorizado recusado'
out="$(ANTHROPIC_API_KEY=only-test-placeholder bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --allow-model --claude-bin "$SP/no-cli")"; code=$?
assert_eq 3 "$code" 'dreaming-propostas/8 CLI ausente recusa antes dispatch'
# Adapter somente --help com CLI falsa: guard prova flags, sem chamada paga.
fake="$SP/fake-claude"; cat > "$fake" <<'FAKE'
#!/usr/bin/env bash
if [ "${1-}" = --help ]; then
  echo '--bare --tools --strict-mcp-config --mcp-config --no-session-persistence --output-format --max-budget-usd --system-prompt --model'
  exit 0
fi
printf '%s\n' "$@" > "$DREAM_FAKE_ARGS"
cat >/dev/null
if [ "${DREAM_FAKE_TIMEOUT-}" = 1 ]; then
  ( sleep 3; printf 'orphan\n' > "$DREAM_FAKE_ORPHAN" ) &
  wait
  exit 0
fi
if [ "${DREAM_FAKE_BAD-}" = 1 ]; then
  printf '%s\n' '{"type":"result","subtype":"error_during_execution","is_error":false,"result":"{\"findings\":[]}"}'
  exit 0
fi
printf '%s\n' '{"type":"result","subtype":"success","is_error":false,"result":"{\"findings\":[]}"}'
FAKE
chmod +x "$fake"
bash "$ROOT/hooks/dream-executor" --probe --claude-bin "$fake"; code=$?
assert_eq 0 "$code" 'dreaming-propostas/8 capability probe offline'
export DREAM_FAKE_ARGS="$SP/fake-args"
ANTHROPIC_API_KEY=test-placeholder bash "$ROOT/hooks/dream-executor" --claude-bin "$fake" --request "$dir/request-0.json" --budget-usd 0.2 --timeout-seconds 1 --role curator > "$SP/adapter.json"; code=$?
assert_eq 0 "$code" 'dreaming-propostas/8 adapter só CLI falsa'
assert_contains "$(cat "$DREAM_FAKE_ARGS")" '--bare' 'dreaming-propostas/2 bare obrigatório'
assert_contains "$(cat "$DREAM_FAKE_ARGS")" $'--model\nsonnet' 'dreaming-propostas/8 alias de modelo explícito no contrato'
assert_contains "$(cat "$DREAM_FAKE_ARGS")" $'--tools\n\n--strict-mcp-config' 'dreaming-propostas/2 tools vazio obrigatório'
assert_not_contains "$(cat "$DREAM_FAKE_ARGS")" '--dangerously-skip-permissions' 'dreaming-propostas/2 sem bypass'
out="$(DREAM_FAKE_BAD=1 ANTHROPIC_API_KEY=test-placeholder bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 1 --timeout-seconds 1 --max-budget-usd 1 --allow-model --claude-bin "$fake" --new-run bad-envelope)"; code=$?
assert_eq 1 "$code" "dreaming-propostas/8 envelope CLI com subtype erro não é sucesso ($out)"
export DREAM_FAKE_ORPHAN="$SP/orphan"
DREAM_FAKE_TIMEOUT=1 ANTHROPIC_API_KEY=test-placeholder bash "$ROOT/hooks/dream-executor" --claude-bin "$fake" --request "$dir/request-0.json" --budget-usd 0.2 --timeout-seconds 1 --role curator > "$SP/timeout-adapter.json" 2>"$SP/timeout-adapter.err"; code=$?
assert_eq 124 "$code" 'dreaming-propostas/5 timeout real do adapter termina execução falsa'
sleep 3
assert_no_file "$DREAM_FAKE_ORPHAN" 'dreaming-propostas/5 filho falso não continua após timeout'
assert_eq "$before" "$(sha256sum < "$project/MEMORY.md")" 'dreaming-propostas/4 memória intacta após erros'
report
