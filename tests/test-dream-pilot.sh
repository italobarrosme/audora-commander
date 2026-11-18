#!/usr/bin/env bash
# piloto-dreaming — planejamento puro com corpus real e somente fixtures locais.
source "$(dirname "$0")/lib.sh"
DREAM="$ROOT/hooks/dream"
q() { perl -MJSON::PP -0777 -e 'binmode STDOUT,":encoding(UTF-8)";my$d=decode_json(join "",<STDIN>);for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
project="$SP/projeto raíz"; mkdir -p "$project"
printf 'CANARY-MEMORY-PRIVATE\r\n' > "$project/MEMORY.md"
perl -MJSON::PP -MCwd=abs_path -MEncode=decode -e 'my($r,$p)=@ARGV;open my$f,">:raw",$p or die$!;my$j=JSON::PP->new->canonical->utf8;for my$n(1..2){print$f $j->encode({cwd=>decode("UTF-8",abs_path($r)),sessionId=>"s$n",rootSessionId=>"r$n",type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"c$n",name=>"Read",input=>{file_path=>"CANARY-INPUT"}}]}}),"\n"}close$f' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id pilot-fixture --input trace.jsonl --output .audora/traces/corpus.json > "$SP/normalize.json"
normalized=$?; assert_eq 0 "$normalized" 'piloto-dreaming/1 corpus do normalizador real'
if [ "$normalized" -ne 0 ]; then cat "$SP/normalize.json" >&2; report; exit 1; fi
fake="$SP/CLI proibido"; printf '#!/usr/bin/env bash\nprintf "chamado\\n" > "%s"\nexit 91\n' "$SP/cli-called" > "$fake"; chmod +x "$fake"
run() { out="$(bash "$DREAM" pilot-plan --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls "${PILOT_CALLS-5}" --timeout-seconds "${PILOT_SECONDS-30}" --max-budget-usd "${PILOT_GENERATION-0.10}" --evaluation-model "${PILOT_MODEL-claude-sonnet-4-5-20250929}" --evaluation-budget-usd "${PILOT_EVALUATION-0.20}" --claude-bin "$fake" "$@" 2>"$SP/err")"; code=$?; err="$(cat "$SP/err")"; }
snapshot() { perl -MFile::Find -MDigest::SHA=sha256_hex -e 'my$r=shift;my@rows;find({no_chdir=>1,wanted=>sub{my$p=$File::Find::name;return if$p eq$r;my$t=-l$p?"l":-d$p?"d":"f";my$b="";if($t eq"f"){open my$f,"<:raw",$p or die$!;local$/;$b=<$f>;close$f}push@rows,substr($p,length($r))."\0$t\0".sha256_hex($b)}},$r);print sha256_hex(join"\n",sort@rows)' "$project"; }
before="$(snapshot)"
run
assert_eq 0 "$code" 'piloto-dreaming/1 plano válido sem execução'
if [ "$code" -ne 0 ]; then printf 'diagnóstico: %s %s\n' "$out" "$err" >&2; report; exit 1; fi
assert_empty "$err" 'piloto-dreaming/1 sem warnings'
assert_no_file "$SP/cli-called" 'piloto-dreaming/1 CLI não foi consultado'
assert_eq "$before" "$(snapshot)" 'piloto-dreaming/1 bytes e diretórios preservados'
assert_no_file "$project/.audora/dream" 'piloto-dreaming/1 diretório de runs não criado'
assert_eq false "$(q execution_authorized <<< "$out")" 'piloto-dreaming/5 plano não autoriza execução'
assert_eq false "$(q execution_ready <<< "$out")" 'piloto-dreaming/4 prontidão não inventada'
assert_eq 0.3000 "$(q budget total_requested_usd <<< "$out")" 'piloto-dreaming/3 soma decimal exata'
assert_eq null "$(q steps evaluation argv <<< "$out")" 'piloto-dreaming/5 avaliação aguarda artefatos'
assert_not_contains "$out" CANARY-MEMORY-PRIVATE 'piloto-dreaming/1 memória bruta não vaza'
first="$out"; run
assert_eq "$first" "$out" 'piloto-dreaming/1 plano determinístico byte a byte'
assert_file "$ROOT/templates/dream-pilot-plan-schema.json" 'piloto-dreaming/1 schema próprio de plano'
assert_eq blocked "$(q status <<< "$out")" 'piloto-dreaming/4 legado não qualifica publicação'
assert_contains "$(q blockers <<< "$out")" managed_store_required 'piloto-dreaming/4 ausência de store explícita'
assert_contains "$(q blockers <<< "$out")" active_policy_required 'piloto-dreaming/4 ausência de política explícita'
assert_contains "$(q blockers <<< "$out")" 'Qualifica' 'piloto-dreaming/4 diagnósticos em português UTF8'
assert_eq ok "$(perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);print $d->{blockers}[0]{message}=~/\x{e7}\x{e3}/?"ok":"bad"' <<< "$out")" 'piloto-dreaming/4 acentos do diagnóstico preservados'
assert_eq not_probed "$(q cli compatibility <<< "$out")" 'piloto-dreaming/4 CLI sem probe'
assert_eq not_inspected "$(q cli key_presence <<< "$out")" 'piloto-dreaming/4 chave não inspecionada'
assert_eq sonnet-alias-unverified "$(q models generation identity <<< "$out")" 'piloto-dreaming/5 alias E7 permanece explícito'
assert_eq 18 "$(q budget evaluation max_calls <<< "$out")" 'piloto-dreaming/3 comparação E8 separada de geração'
assert_eq false "$(q budget billing_enforced <<< "$out")" 'piloto-dreaming/3 limites não garantem cobrança'
assert_eq true "$(q steps generation authorization_required <<< "$out")" 'piloto-dreaming/5 argv futuro exige autorização'
assert_contains "$(q steps generation argv <<< "$out")" 'projeto ra' 'piloto-dreaming/5 argv preserva caminho com espaço'
assert_eq null "$(q steps publication argv <<< "$out")" 'piloto-dreaming/5 publicação sem comando prematuro'
assert_eq true "$(q steps publication separate_approval_required <<< "$out")" 'piloto-dreaming/5 publicação exige aprovação separada'
canonical="$(perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e 'my$j=JSON::PP->new->canonical->utf8;my$d=$j->decode(<>);my$id=delete$d->{id};print sha256_hex($j->encode($d)) eq$id?"ok":"bad"' <<< "$out")"
assert_eq ok "$canonical" 'piloto-dreaming/1 ID cobre o plano inteiro sem id'
manifest="$(bash "$ROOT/hooks/doctor" manifest --root "$ROOT")"
assert_eq "$(q digest <<< "$manifest")" "$(q binding plugin_sha256 <<< "$out")" 'piloto-dreaming/1 manifesto completo de distribuição'
assert_eq "$(sha256sum < "$project/.audora/traces/corpus.json" | cut -d' ' -f1)" "$(q binding corpus_sha256 <<< "$out")" 'piloto-dreaming/1 corpus vinculado por bytes'
assert_eq "$(sha256sum < "$project/MEMORY.md" | cut -d' ' -f1)" "$(q snapshot targets 0 sha256 <<< "$out")" 'piloto-dreaming/1 alvo vinculado por bytes'
# Toda entrada recusada usa o parser E7, sem criar runs/locks.
cp "$project/.audora/traces/corpus.json" "$SP/corpus-good"
for mutation in foreign event-project source line duplicate coverage version; do
 cp "$SP/corpus-good" "$project/.audora/traces/corpus.json"
 # A mutação deve chegar ao Perl sem interpolar código ou dados do corpus.
 MUTATION="$mutation" perl -MJSON::PP -0777 -pi -e 'my$d=decode_json($_);my$m=$ENV{MUTATION};if($m eq"foreign"){$d->{manifest}{project_root_id}="0"x64}elsif($m eq"event-project"){$d->{events}[0]{project_id}="0"x64}elsif($m eq"source"){$d->{events}[0]{evidence}[0]{source_id}="0"x64}elsif($m eq"line"){$d->{events}[0]{evidence}[0]{line}=999999}elsif($m eq"duplicate"){push@{$d->{events}},$d->{events}[0]}elsif($m eq"coverage"){$d->{manifest}{coverage}{complete}=JSON::PP::true}else{$d->{schema_version}="1"}$_=encode_json($d)' "$project/.audora/traces/corpus.json"
 before="$(snapshot)"; run; planned_code="$code"; planned_error="$(q error <<< "$out")"
 offline="$(bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses never-needed.json)"; offline_code=$?
 assert_eq 2 "$planned_code" "piloto-dreaming/2 corpus inválido $mutation recusado"
 assert_eq "$offline_code:$(q error <<< "$offline")" "$planned_code:$planned_error" "piloto-dreaming/2 mesmo validador E7 para $mutation"
 assert_eq "$before" "$(snapshot)" "piloto-dreaming/2 entrada $mutation não altera bytes"
done
cp "$SP/corpus-good" "$project/.audora/traces/corpus.json"
for bad in 0 0.0000 -1 10000 9999.99999 0.00001 01 1e2 NaN true null '[]' '{}' ''; do
 PILOT_GENERATION="$bad" run; assert_eq 2 "$code" "piloto-dreaming/3 geração USD inválido '$bad'"
 PILOT_EVALUATION="$bad" run; assert_eq 2 "$code" "piloto-dreaming/3 avaliação USD inválido '$bad'"
done
PILOT_GENERATION=9999.9999 PILOT_EVALUATION=9999.9999 run
assert_eq 19999.9998 "$(q budget total_requested_usd <<< "$out")" 'piloto-dreaming/3 soma máxima sem overflow'
PILOT_GENERATION=0.0001 PILOT_EVALUATION=0.0001 run
assert_eq 0.0002 "$(q budget total_requested_usd <<< "$out")" 'piloto-dreaming/3 unidade mínima exata'
PILOT_CALLS=6 run; assert_eq 2 "$code" 'piloto-dreaming/3 geração não ultrapassa cinco chamadas'
PILOT_SECONDS=301 run; assert_eq 2 "$code" 'piloto-dreaming/3 timeout limitado'
PILOT_MODEL=sonnet run; assert_eq 2 "$code" 'piloto-dreaming/4 avaliação exige modelo datado'
run --allow-model; assert_eq 2 "$code" 'piloto-dreaming/5 plano não recebe autorização de execução'
run --offline-responses anything; assert_eq 2 "$code" 'piloto-dreaming/5 plano não executa offline'
run --target MEMORY.md; assert_eq 2 "$code" 'piloto-dreaming/2 alvo duplicado recusado'
assert_no_file "$project/.audora/dream" 'piloto-dreaming/2 nenhum erro cria pasta oculta de run'
# Corpus E7 válido acima de 1MiB deve antecipar incompatibilidade E8.
perl -MJSON::PP -0777 -pi -e 'my$d=decode_json($_);$d->{anomalies}=[{event_id=>"0"x64,padding=>"x"x1048576}];$_=encode_json($d)' "$project/.audora/traces/corpus.json"
run
assert_eq 0 "$code" 'piloto-dreaming/4 corpus grande continua inspecionável'
assert_contains "$(q blockers <<< "$out")" evaluation_corpus_too_large 'piloto-dreaming/4 limite E8 antecipado antes de gastar'
assert_not_contains "$out" padding 'piloto-dreaming/1 dados extras não vazam ao plano'
cp "$SP/corpus-good" "$project/.audora/traces/corpus.json"
perl -MJSON::PP -0777 -pi -e 'my$d=decode_json($_);$_->{root_session_id}="unknown" for@{$d->{events}};$_=encode_json($d)' "$project/.audora/traces/corpus.json"
run
assert_contains "$(q blockers <<< "$out")" insufficient_root_session_support 'piloto-dreaming/4 sessões insuficientes explicitadas'
cp "$SP/corpus-good" "$project/.audora/traces/corpus.json"
# Caminhos de argv permanecem argumentos separados e preservam Unicode.
mkdir -p "$project/docs/audora/memory"
printf 'CANARY-UNICODE-MEMORY\n' > "$project/docs/audora/memory/ação.md"
run --target docs/audora/memory/ação.md
assert_eq 0 "$code" 'piloto-dreaming/1 alvo Unicode aceito sem enfraquecer caminho'
assert_eq docs/audora/memory/ação.md "$(q snapshot targets 1 path <<< "$out")" 'piloto-dreaming/1 alvo Unicode preservado no plano'
assert_eq "$(perl -MCwd=abs_path -e 'print abs_path(shift)' "$project")" "$(q steps generation argv 4 <<< "$out")" 'piloto-dreaming/5 raiz em argv preserva bytes Unicode'
assert_not_contains "$out" CANARY-UNICODE-MEMORY 'piloto-dreaming/1 memória do alvo Unicode não vaza'
rm -- "$project/docs/audora/memory/ação.md"
old_project="$project"; project="$SP/root-inexistente"; run
assert_eq 3 "$code" 'piloto-dreaming/2 raiz inexistente recusada'
assert_no_file "$project" 'piloto-dreaming/2 raiz não é criada por inspeção'
project="$old_project"
# Regressão E7: a inspeção e run/show compartilham caminhos físicos Unicode.
printf '{"schema_version":1,"responses":[{"findings":[]}]}' > "$project/responses.json"
offline="$(bash "$DREAM" run --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses responses.json)"; offline_code=$?
assert_eq 0 "$offline_code" 'piloto-dreaming/6 E7 run aceita raiz Unicode'
rid="$(q id <<< "$offline")"
shown="$(bash "$DREAM" show --root "$project" --run "$rid")"; shown_code=$?
assert_eq 0 "$shown_code" 'piloto-dreaming/6 E7 show aceita raiz Unicode'
assert_eq "$rid" "$(q id <<< "$shown")" 'piloto-dreaming/6 run/show mantém identidade'
# Store/política só são ativados neste fixture por setup explícito do teste.
source "$(dirname "$0")/memory-store-lib.sh"
new_project "$project"; init_project "$project"
assert_eq 0 "$code" 'piloto-dreaming/2 fixture gerenciada inicializada'
before="$(snapshot)"; run
assert_eq 0 "$code" 'piloto-dreaming/2 snapshot gerenciado sem recuperação'
assert_eq managed-cooperative "$(q snapshot mode <<< "$out")" 'piloto-dreaming/2 modo gerenciado explícito'
assert_eq "$revision" "$(q snapshot base_revision <<< "$out")" 'piloto-dreaming/2 revisão gerenciada preservada'
selected="$(q snapshot selected_files_sha256 <<< "$out")"
[ "$revision" != "$selected" ] && ok || ko 'piloto-dreaming/2 revisão gerenciada não confunde hash dos alvos'
assert_eq "$before" "$(snapshot)" 'piloto-dreaming/2 leitura gerenciada não grava'
assert_contains "$(q blockers <<< "$out")" active_policy_required 'piloto-dreaming/4 store sozinho não ativa política'
assert_not_contains "$(q blockers <<< "$out")" managed_store_required 'piloto-dreaming/4 store existente reconhecido'
# O lock preexistente é obrigatório em leitura pura, nunca recriado.
mv "$project/.audora/memory-store.lock" "$SP/saved-lock"
before="$(snapshot)"; run
assert_eq 3 "$code" 'piloto-dreaming/2 lock ausente recusa snapshot'
assert_no_file "$project/.audora/memory-store.lock" 'piloto-dreaming/2 não recria lock oculto'
assert_eq "$before" "$(snapshot)" 'piloto-dreaming/2 ausência de lock preserva fixture'
mv "$SP/saved-lock" "$project/.audora/memory-store.lock"
printf 'estado pendente\n' > "$SP/after"
request_files "$SP/request.json" "$revision" PRD.md "$SP/after"
AUDORA_MEMORY_STORE_TESTING=1 runstore transact --root "$project" --request "$SP/request.json" --failpoint prepared
[ "$code" -ne 0 ] && ok || ko 'piloto-dreaming/2 setup de transação interrompida'
before="$(snapshot)"; run
assert_eq 3 "$code" 'piloto-dreaming/2 pendência recusa sem recuperar'
assert_eq "$before" "$(snapshot)" 'piloto-dreaming/2 transação pendente permanece byte a byte'
runstore recover --root "$project"; revision="$(q revision <<< "$out")"
printf '{"schema_version":1,"mode":"managed-cooperative","principals":{"alice":{"role":"agent","nodes":["docs/audora/memory/n1.md"]}}}' > "$SP/policy.json"
runstore policy-enable --root "$project" --policy-file "$SP/policy.json" --acknowledge-cooperative
assert_eq 0 "$code" 'piloto-dreaming/4 setup de política explícita no fixture'
policy_sha="$(q policy_sha256 <<< "$out")"; before="$(snapshot)"; run
assert_eq 0 "$code" 'piloto-dreaming/4 política ativa inspecionada'
assert_eq planning-only "$(q status <<< "$out")" 'piloto-dreaming/4 inspeção sem bloqueios continua só planejamento'
assert_eq active "$(q policy status <<< "$out")" 'piloto-dreaming/4 política existente reconhecida'
assert_eq "$policy_sha" "$(q policy sha256 <<< "$out")" 'piloto-dreaming/4 política vinculada por digest'
assert_eq false "$(q execution_ready <<< "$out")" 'piloto-dreaming/5 política ativa não autoriza executar'
assert_eq "$before" "$(snapshot)" 'piloto-dreaming/1 leitura de política preserva bytes'
# Pacote sem tests é válido para doctor, mas não tem runner E8.
package="$SP/package"; mkdir "$package"
for part in .claude-plugin agents hooks skills templates install.cmd install.sh; do cp -R "$ROOT/$part" "$package/$part"; done
original_dream="$DREAM"; DREAM="$package/hooks/dream"; before="$(snapshot)"; run
assert_eq 0 "$code" 'piloto-dreaming/4 pacote sem tests ainda gera diagnóstico'
assert_contains "$(q blockers <<< "$out")" evaluation_runner_unavailable 'piloto-dreaming/4 ausência real de runner antes de gastar'
assert_eq null "$(q binding runner_sha256 <<< "$out")" 'piloto-dreaming/4 runner ausente sem digest inventado'
assert_eq "$before" "$(snapshot)" 'piloto-dreaming/1 pacote só inspeciona'
DREAM="$original_dream"
assert_no_file "$SP/cli-called" 'piloto-dreaming/1 nenhum caso chama CLI'
report
