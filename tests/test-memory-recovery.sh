#!/usr/bin/env bash
# memoria-transacional/5,/6,/8 — interrupção real de processo, sem journal sole.
source "$(dirname "$0")/lib.sh"
source "$(dirname "$0")/memory-store-lib.sh"
assert_file "$STORE" 'memoria-transacional/5 gateway existe'
if [ ! -f "$STORE" ]; then report; exit 1; fi
p="$SP/init-crash";new_project "$p"
AUDORA_MEMORY_STORE_TESTING=1 runstore init --root "$p" --acknowledge-raw-backups --failpoint prepared
assert_eq 90 "$code" 'memoria-transacional/5 init interrompido após preparação'
runstore read --root "$p" --target PRD.md
assert_eq 0 "$code" 'memoria-transacional/5 primeira leitura recupera init'
assert_eq 'byte-before' "$(tr -d '\r\n' < "$p/PRD.md")" 'memoria-transacional/5 init recuperado preserva memória'
for point in prepared apply:1 applied committed; do
  p="$SP/crash-${point//:/-}";new_project "$p";init_project "$p"
  assert_eq 0 "$code" "memoria-transacional/5 init $point"
  printf 'novo PRD\n' > "$SP/prd";printf 'novo CHANGELOG\n' > "$SP/changelog"
  request_files "$SP/request.json" "$revision" PRD.md "$SP/prd" CHANGELOG.md "$SP/changelog"
  AUDORA_MEMORY_STORE_TESTING=1 runstore transact --root "$p" --request "$SP/request.json" --failpoint "$point"
  assert_eq 90 "$code" "memoria-transacional/5 crash real $point"
  runstore read --root "$p" --target PRD.md --target CHANGELOG.md
  assert_eq 0 "$code" "memoria-transacional/5 leitor recupera $point"
  assert_eq "$(sha256sum < "$SP/prd")" "$(sha256sum < "$p/PRD.md")" "memoria-transacional/5 PRD final $point"
  assert_eq "$(sha256sum < "$SP/changelog")" "$(sha256sum < "$p/CHANGELOG.md")" "memoria-transacional/5 CHANGELOG final $point"
done
p="$SP/clone-source";new_project "$p";init_project "$p"
printf 'clone-after\n' > "$SP/after";request_files "$SP/clone.json" "$revision" PRD.md "$SP/after"
AUDORA_MEMORY_STORE_TESTING=1 runstore transact --root "$p" --request "$SP/clone.json" --failpoint prepared
assert_eq 90 "$code" 'memoria-transacional/5 prepared antes de clone'
before_no_recover="$(sha256sum < "$p/PRD.md")"
runstore read --root "$p" --no-recover --target PRD.md
assert_eq 1 "$code" 'memoria-transacional/2 leitura estrita não recupera intent pendente'
assert_contains "$out" pending_recovery 'memoria-transacional/2 recuperação exigida explicitamente'
assert_eq "$before_no_recover" "$(sha256sum < "$p/PRD.md")" 'memoria-transacional/2 read no-recover não altera memória'
clone="$SP/clone";mkdir -p "$clone";cp -R "$p/docs" "$p/MEMORY.md" "$p/PRD.md" "$clone/"
assert_no_file "$clone/.audora" 'memoria-transacional/5 clone sem pasta operacional'
runstore read --root "$clone" --no-recover --target PRD.md
assert_eq 1 "$code" 'memoria-transacional/2 leitura pura de clone exige preparar lock'
assert_contains "$out" lock_setup_required 'memoria-transacional/2 motivo sem setup'
assert_no_file "$clone/.audora" 'memoria-transacional/2 leitura pura não cria pasta operacional'
runstore recover --root "$clone"
assert_eq 0 "$code" 'memoria-transacional/5 clone recupera só da parte versionável'
assert_eq clone-after "$(cat "$clone/PRD.md")" 'memoria-transacional/5 bytes após clone'

p="$SP/drift";new_project "$p";init_project "$p"
printf 'target-after\n' > "$SP/after";request_files "$SP/drift.json" "$revision" PRD.md "$SP/after"
AUDORA_MEMORY_STORE_TESTING=1 runstore transact --root "$p" --request "$SP/drift.json" --failpoint prepared
assert_eq 90 "$code" 'memoria-transacional/6 preparado para drift'
printf 'external-canary\n' > "$p/PRD.md"
count_before="$(find "$p/docs/audora/provenance/transactions" -type f | wc -l)"
runstore recover --root "$p"
assert_eq 1 "$code" 'memoria-transacional/6 recovery recusa drift'
assert_eq external-canary "$(cat "$p/PRD.md")" 'memoria-transacional/6 edição alheia preservada'
assert_eq "$count_before" "$(find "$p/docs/audora/provenance/transactions" -type f | wc -l)" 'memoria-transacional/6 backups e intent preservados'

p="$SP/tamper";new_project "$p";init_project "$p"
blob="$(find "$p/docs/audora/provenance/transactions/blobs" -type f | head -1)";printf 'TAMPER\n' > "$blob"
runstore revision --root "$p"
assert_eq 2 "$code" 'memoria-transacional/8 adulteração de blob recusa mesmo leitura'
p="$SP/artifact";new_project "$p";init_project "$p"
printf 'unexpected\n' > "$p/docs/audora/provenance/transactions/unexpected.txt"
runstore revision --root "$p"
assert_eq 2 "$code" 'memoria-transacional/8 artefato inesperado na raiz recusa'
report
