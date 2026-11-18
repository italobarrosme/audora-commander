#!/usr/bin/env bash
# Contrato de inspeção pura: nenhum relatório inválido pode recuperar um intent.
prepare_purity_fixture() {
  local pure_root="$SP/pure-project" before_hash old_revision
  new_project "$pure_root"; init_project "$pure_root"; old_revision="$revision"
  before_hash="$(sha256sum < "$pure_root/PRD.md")"
  printf 'intent pendente\n' > "$SP/pure-after.md"
  request_files "$SP/pure-request.json" "$old_revision" PRD.md "$SP/pure-after.md"
  AUDORA_MEMORY_STORE_TESTING=1 runstore transact --root "$pure_root" --request "$SP/pure-request.json" --failpoint prepared
  assert_eq 90 "$code" 'pureza: intent sintético ficou pendente'
  runstore prepare-proposal --root "$pure_root" --proposal-file "$SP/missing-pure-proposal.json" --evaluation-file "$SP/missing-pure-evaluation.json"
  assert_eq 1 "$code" 'pureza: inspeção recusa intent pendente por padrão'
  assert_contains "$out" 'pending_recovery' 'pureza: exige recover separado antes de qualificar'
  assert_eq "$before_hash" "$(sha256sum < "$pure_root/PRD.md")" 'pureza: nenhum alvo muda antes da recusa'
}
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  source "$(dirname "$0")/lib.sh"
  source "$ROOT/tests/memory-store-lib.sh"
  prepare_purity_fixture
  report
fi
