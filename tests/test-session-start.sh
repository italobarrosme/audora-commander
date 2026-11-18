#!/usr/bin/env bash
# hook SessionStart cita memory e as fases; JSON válido.
source "$(dirname "$0")/lib.sh"
o="$(bash "$ROOT/hooks/session-start")"
assert_contains "$o" '"hookEventName": "SessionStart"' "session-start JSON"
assert_contains "$o" 'memory, scope, plan, execute, e2e, validate' "session-start fases"
assert_contains "$o" 'MEMORY.md' "session-start cita MEMORY.md"
printf '%s' "$o" | perl -MJSON::PP -0777 -e 'decode_json(join "", <STDIN>)' 2>/dev/null && ok || ko "session-start JSON inválido"
h="$(cat "$ROOT/hooks/hooks.json")"
assert_contains "$h" 'memory-guard' "hooks.json memory-guard"; assert_contains "$h" 'memory-validate' "hooks.json memory-validate"
assert_not_contains "$o" 'worktree' "corte-sem-uso/9 session-start sem worktree"

# distribuicao-verificavel — metadados leves não são prova de integração.
context_of() {
  printf '%s' "$1" | perl -MJSON::PP -MEncode -0777 -ne '
    my $d = decode_json($_);
    print Encode::encode("UTF-8", $d->{hookSpecificOutput}{additionalContext});'
}
context="$(context_of "$o")"
version="$(perl -MJSON::PP -0777 -ne 'print decode_json($_)->{version}' "$ROOT/.claude-plugin/plugin.json")"
origin="$(cd "$ROOT" && pwd -P)"
assert_contains "$context" "versão $version" 'distribuicao-verificavel session-start identifica versão'
assert_contains "$context" "origem $origin" 'distribuicao-verificavel session-start identifica origem'
assert_contains "$context" 'Integridade e integração não verificadas' 'distribuicao-verificavel session-start não confunde presença e integração'
assert_not_contains "$context" 'Framework audora-commander ativo.' 'distribuicao-verificavel session-start não declara controles ativos'
assert_contains "$context" 'Instrução direta do usuário vale mais que o framework.' 'distribuicao-verificavel session-start preserva override humano'
size="$(printf '%s' "$context" | wc -c)"
[ "$size" -le 2048 ] && ok || ko "distribuicao-verificavel contexto inicial $size > 2048 bytes"

# A fixture só precisa do hook e do manifesto. Outros hooks são canários.
fixture="$SP/pacote com espaço-ação"
mkdir -p "$fixture/hooks" "$fixture/.claude-plugin"
cp "$ROOT/hooks/session-start" "$fixture/hooks/session-start"
printf '{"version":"1.2.3"}\n' > "$fixture/.claude-plugin/plugin.json"
printf '#!/usr/bin/env bash\ntouch "%s/executou-hook-alvo"\n' "$SP" > "$fixture/hooks/doctor"
chmod +x "$fixture/hooks/doctor"
run_fixture() {
  fixture_json="$(bash "$fixture/hooks/session-start")"; code=$?
  assert_eq 0 "$code" 'distribuicao-verificavel hook disponível mesmo com metadata inválida'
  fixture_context="$(context_of "$fixture_json")"
}
run_fixture
assert_contains "$fixture_context" 'versão 1.2.3' 'distribuicao-verificavel versão vem do manifesto da própria origem'
fixture_origin="$(cd "$fixture" && pwd -P)"
assert_contains "$fixture_context" "origem $fixture_origin" 'distribuicao-verificavel espaço e Unicode na origem'
assert_no_file "$SP/executou-hook-alvo" 'distribuicao-verificavel session-start não executa doctor ou outros hooks'

printf '{"version":' > "$fixture/.claude-plugin/plugin.json"
run_fixture
assert_contains "$fixture_context" 'versão unknown' 'distribuicao-verificavel JSON inválido não inventa versão'
assert_contains "$fixture_context" 'MEMORY.md' 'distribuicao-verificavel metadata inválida preserva ponteiro'
export AUDORA_SESSION_CANARY="$SP/executou-json"
cat > "$fixture/.claude-plugin/plugin.json" <<'JSON'
{"version":"$(touch \"$AUDORA_SESSION_CANARY\")"}
JSON
run_fixture
assert_contains "$fixture_context" 'versão unknown' 'distribuicao-verificavel versão fora do contrato vira unknown'
assert_no_file "$SP/executou-json" 'distribuicao-verificavel metadata não executa comandos'
unset AUDORA_SESSION_CANARY
rm "$fixture/.claude-plugin/plugin.json"
run_fixture
assert_contains "$fixture_context" 'versão unknown' 'distribuicao-verificavel manifesto ausente preserva disponibilidade'

# Aspas reais são válidas em POSIX; NTFS pode recusá-las explicitamente.
quoted="$SP/origem com \"aspas\" e ação"
if mkdir -p "$quoted/hooks" "$quoted/.claude-plugin" 2>/dev/null; then
  cp "$ROOT/hooks/session-start" "$quoted/hooks/session-start"
  printf '{"version":"2.3.4"}\n' > "$quoted/.claude-plugin/plugin.json"
  fixture="$quoted"
  run_fixture
  fixture_origin="$(cd "$fixture" && pwd -P)"
  assert_contains "$fixture_context" "origem $fixture_origin" 'distribuicao-verificavel origem com aspas tem JSON escapado'
else
  echo 'SKIP: nome de diretório com aspas indisponível nesta plataforma'
fi
report
