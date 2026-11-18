#!/usr/bin/env bash
# memoria-transacional/2,/9 — query e proveniência reconhecem modo gerenciado.
source "$(dirname "$0")/lib.sh"
STORE="$ROOT/hooks/memory-store"; QUERY="$ROOT/hooks/memory-query"; PROV="$ROOT/hooks/memory-provenance"
probe="$SP/marker"; mkdir -p "$probe/docs/audora/provenance/transactions"
printf '{}\n' > "$probe/docs/audora/provenance/transactions/store.json"
probe_out="$(bash "$PROV" verify --root "$probe")"; probe_code=$?
assert_eq 1 "$probe_code" 'memoria-transacional/9 marker encaminha antes da verificação legada'
assert_contains "$probe_out" 'managed_store_required' 'memoria-transacional/9 marker não é prova de integridade'
assert_file "$STORE" 'memoria-transacional/2 gateway existe'
if [ ! -f "$STORE" ]; then report; exit 1; fi
json() { perl -MJSON::PP -0777 -e 'my $d=decode_json(join "",<STDIN>);for(@ARGV){$d=$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:""' "$@"; }
project="$SP/projeto raíz"; mkdir -p "$project/docs/audora/memory" "$project/docs/audora/arquivo"
cat > "$project/MEMORY.md" <<'MEM'
memory-schema: 1
# Memória
## Propósito
Projeto sintético.
## Constituição
- stack: Markdown
## Aprendizados
## Índice de nós
- a | in-progress | A | resumo | teste | a.md
- b | delivered | B → docs/audora/arquivo/b.md
MEM
cat > "$project/docs/audora/memory/a.md" <<'NODE'
---
id: a
estado: in-progress
origem: humano
depende-de: [b]
arquivos: []
keywords: [teste]
resumo: resumo
atualizado-em: 2026-11-17
---
# a
## objetivo
NODE-BODY-CANARY
## criterios-aceite
- **a/1** — QUANDO solicitado O SISTEMA DEVE funcionar.
## fora-de-escopo
Outras funções.
## decisoes
## delta
## e2e
## feedback-reprovacao
NODE
printf '# ARCHIVE-CANARY\n' > "$project/docs/audora/arquivo/b.md"
out="$(bash "$STORE" init --root "$project" --acknowledge-raw-backups)"; code=$?
assert_eq 0 "$code" 'memoria-transacional/1 fixture ativada explicitamente'
out="$(bash "$PROV" capture --root "$project" --target MEMORY.md)"; code=$?
assert_eq 1 "$code" 'memoria-transacional/9 observação legada encaminha ao gateway'
assert_contains "$out" 'managed_store_required' 'memoria-transacional/9 modo explícito sem inventar drift'
out="$(bash "$QUERY" index --root "$project" --id a)"; code=$?
assert_eq 0 "$code" 'memoria-transacional/2 query gerenciada aceita'
assert_eq 2 "$(json returned <<< "$out")" 'memoria-transacional/2 dependência delivered resolvida'
assert_contains "$out" 'managed_revision' 'memoria-transacional/2 revisão do snapshot informada'
assert_contains "$out" 'managed-canonical-tree' 'memoria-transacional/2 escopo de integridade não é bytes do parser'
fm_bytes="$(awk '{print} NR>1 && /^---$/ {exit}' "$project/docs/audora/memory/a.md" | wc -c)"
expected_bytes=$(( $(wc -c < "$project/MEMORY.md") + fm_bytes ))
assert_eq "$expected_bytes" "$(json bytes_read <<< "$out")" 'memoria-transacional/2 bytes do parser são índice e frontmatter, sem corpos'
assert_not_contains "$out" 'ARCHIVE-CANARY' 'memoria-transacional/2 corpus arquivado não entra na resposta'
assert_not_contains "$out" 'NODE-BODY-CANARY' 'memoria-transacional/2 só frontmatter do nó entra no parser'

# Um escritor real entre a leitura do índice e a do nó invalida o snapshot.
# O wrapper só coordena a barreira; read/transact continuam sendo o gateway real.
bash "$STORE" read --root "$project" --target docs/audora/memory/a.md > "$SP/snapshot.json"
perl -MJSON::PP -MMIME::Base64 -0777 -e '
  my $d=decode_json(<>);my $f=$d->{files}[0];my $bytes=decode_base64($f->{content_base64})."\n# managed change\n";
  print encode_json({schema_version=>1,base_revision=>$d->{revision},changes=>[{path=>$f->{path},content_base64=>encode_base64($bytes,"")}]});
' "$SP/snapshot.json" > "$SP/race.json"
mkdir -p "$SP/query-hooks"; cp "$QUERY" "$SP/query-hooks/memory-query"
export AUDORA_TEST_REAL_STORE="$STORE" AUDORA_TEST_RACE_REQUEST="$SP/race.json" AUDORA_TEST_RACE_MARKER="$SP/race-done"
cat > "$SP/query-hooks/memory-store" <<'WRAPPER'
#!/usr/bin/env bash
response="$(bash "$AUDORA_TEST_REAL_STORE" "$@")"; code=$?
if [ "$code" -eq 0 ] && [ "${1:-}" = read ] && [ ! -e "$AUDORA_TEST_RACE_MARKER" ]; then
  printf 'writer\n' > "$AUDORA_TEST_RACE_MARKER"
  # Extrair --root como argumento, nunca avaliar o valor como código.
  args=("$@"); project_root=''
  for ((i=0;i<${#args[@]}-1;i++)); do if [ "${args[i]}" = --root ]; then project_root="${args[i+1]}"; fi; done
  bash "$AUDORA_TEST_REAL_STORE" transact --root "$project_root" --request "$AUDORA_TEST_RACE_REQUEST" > "$AUDORA_TEST_RACE_MARKER.log" || exit $?
fi
printf '%s\n' "$response"; exit "$code"
WRAPPER
out="$(bash "$SP/query-hooks/memory-query" index --root "$project" --id a)"; code=$?
assert_file "$SP/race-done" 'memoria-transacional/2 escritor executado entre as leituras'
assert_eq 1 "$code" 'memoria-transacional/2 revisão alterada interrompe query'
assert_contains "$out" 'managed_read_failed' 'memoria-transacional/2 conflito de revisão explícito'
assert_not_contains "$out" '"results"' 'memoria-transacional/2 índice e nó de revisões distintas nunca retornam'
unset AUDORA_TEST_REAL_STORE AUDORA_TEST_RACE_REQUEST AUDORA_TEST_RACE_MARKER
printf '\nexternally-modified\n' >> "$project/docs/audora/memory/a.md"
out="$(bash "$QUERY" index --root "$project" --id a)"; code=$?
assert_eq 1 "$code" 'memoria-transacional/2 drift não permite fallback para leitura direta'
assert_contains "$out" 'managed_read_failed' 'memoria-transacional/2 falha gerenciada explícita'
assert_not_contains "$out" '"results"' 'memoria-transacional/2 não devolve resultado parcial'

# Marker incompleto não autoriza voltar ao leitor legado.
incomplete="$SP/incomplete"; mkdir -p "$incomplete/docs/audora/provenance/transactions"
cp "$project/MEMORY.md" "$incomplete/MEMORY.md"
printf '{}\n' > "$incomplete/docs/audora/provenance/transactions/store.json"
out="$(bash "$PROV" verify --root "$incomplete")"; code=$?
assert_eq 1 "$code" 'memoria-transacional/9 marker não comprova integridade legada'
out="$(bash "$QUERY" index --root "$incomplete")"; code=$?
[ "$code" -ne 0 ] && ok || ko 'memoria-transacional/2 marker inválido precisa falhar'
assert_not_contains "$out" '"results"' 'memoria-transacional/2 marker inválido sem fallback'
out="$(bash "$QUERY" search --root "$incomplete")"; code=$?
[ "$code" -ne 0 ] && ok || ko 'memoria-transacional/2 consulta vazia também verifica marker'
assert_not_contains "$out" '"results"' 'memoria-transacional/2 consulta vazia não oculta init interrompido'
report
