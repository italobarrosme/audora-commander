#!/usr/bin/env bash
# memoria-permissionada/10 — diagnóstico nunca confunde cooperação e isolamento.
source "$(dirname "$0")/lib.sh"
source "$ROOT/tests/memory-store-lib.sh"
DOCTOR="$ROOT/hooks/doctor"
project="$SP/project";new_project "$project"
before="$(find "$project" -type f -print0 | sort -z | xargs -0 sha256sum)"
out="$(bash "$DOCTOR" boundary --root "$project" 2>"$SP/err")";code=$?
assert_eq 1 "$code" 'memoria-permissionada/10 ausência de prova é diagnóstico degradado'
assert_eq legacy "$(jfield mode <<< "$out")" 'memoria-permissionada/10 projeto não ativado é legado'
assert_eq unverified "$(jfield enforcement <<< "$out")" 'memoria-permissionada/10 sem inventar enforcement'
assert_eq not_run "$(jfield bypass_probe <<< "$out")" 'memoria-permissionada/10 doctor não executa probe mutante'
assert_eq "$before" "$(find "$project" -type f -print0 | sort -z | xargs -0 sha256sum)" 'memoria-permissionada/10 diagnóstico não escreve'
assert_no_file "$project/.audora" 'memoria-permissionada/10 diagnóstico não prepara lock'

init_project "$project"
assert_eq 0 "$code" 'memoria-permissionada/10 fixture gerenciada real'
cat > "$SP/policy.json" <<'POLICY'
{"schema_version":1,"mode":"managed-cooperative","principals":{"alice":{"role":"agent","nodes":["docs/audora/memory/n1.md"]},"curator":{"role":"curator","nodes":[]},"revisor":{"role":"reviewer","nodes":[]}}}
POLICY
runstore policy-enable --root "$project" --policy-file "$SP/policy.json" --acknowledge-cooperative
assert_eq 0 "$code" 'memoria-permissionada/10 política ativada só na fixture'
out="$(bash "$DOCTOR" boundary --root "$project" 2>"$SP/err")";code=$?
assert_eq 1 "$code" 'memoria-permissionada/10 política funcional ainda degradada sem boundary'
assert_eq managed-cooperative "$(jfield mode <<< "$out")" 'memoria-permissionada/10 modo honesto'
assert_eq active "$(jfield access_policy <<< "$out")" 'memoria-permissionada/10 política inspecionada'
assert_eq unverified "$(jfield identity <<< "$out")" 'memoria-permissionada/10 identidade não autenticada'
assert_eq unverified "$(jfield harness_integration <<< "$out")" 'memoria-permissionada/10 arquivos não provam wiring'
assert_eq external_operator_required "$(jfield publisher_control <<< "$out")" 'memoria-permissionada/10 controle externo explícito'
assert_not_contains "$out" enforced-verified 'memoria-permissionada/10 presença de política não promove modo'

clone="$SP/clone";mkdir -p "$clone"
cp -R "$project/docs" "$project/MEMORY.md" "$project/PRD.md" "$clone/"
clone_before="$(find "$clone" -type f -print0 | sort -z | xargs -0 sha256sum)"
out="$(bash "$DOCTOR" boundary --root "$clone" 2>"$SP/err")";code=$?
assert_eq 1 "$code" 'memoria-permissionada/10 clone sem lock continua degradado'
assert_no_file "$clone/.audora" 'memoria-permissionada/10 inspeção não prepara lock do clone'
assert_eq "$clone_before" "$(find "$clone" -type f -print0 | sort -z | xargs -0 sha256sum)" 'memoria-permissionada/10 inspeção do clone não altera controles'

# Prova negativa controlada: o gateway recusa; Bash do mesmo usuário pode ignorá-lo.
runstore revision --root "$project";rev="$(jfield revision <<< "$out")"
printf 'protected replacement\n' > "$SP/new.md"
request_files "$SP/q.json" "$rev" PRD.md "$SP/new.md"
runstore transact --root "$project" --request "$SP/q.json" --principal alice
assert_eq 1 "$code" 'memoria-permissionada/10 gateway recusa escrita global do agente'
printf 'raw-shell-bypass\n' > "$project/PRD.md"
assert_eq raw-shell-bypass "$(cat "$project/PRD.md")" 'memoria-permissionada/10 shell sem boundary consegue bypass na fixture'
runstore revision --root "$project"
assert_eq 1 "$code" 'memoria-permissionada/10 gateway detecta drift do bypass'

# Nunca executar um helper fornecido pelo alvo inspecionado.
mkdir -p "$project/hooks"
printf 'echo TARGET-HOOK-CANARY > "%s"\n' "$SP/target-ran" > "$project/hooks/memory-store"
out="$(bash "$DOCTOR" boundary --root "$project" 2>"$SP/err")";code=$?
assert_no_file "$SP/target-ran" 'memoria-permissionada/10 hooks do alvo não executados'
assert_not_contains "$out" TARGET-HOOK-CANARY 'memoria-permissionada/10 sem conteúdo do alvo no diagnóstico'
report
