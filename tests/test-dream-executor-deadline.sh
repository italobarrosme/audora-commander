#!/usr/bin/env bash
# Prazo do produto continua estrito; inicialização lenta é responsabilidade da fixture.
source "$(dirname "$0")/lib.sh"
fake="$SP/slow-fake-claude"
cat > "$fake" <<'FAKE'
#!/usr/bin/env bash
case "${1-}" in
 --help) echo '--bare --tools --strict-mcp-config --mcp-config --no-session-persistence --output-format --max-budget-usd --system-prompt --model'; exit 0 ;;
 --version) echo '2.1.300'; exit 0 ;;
esac
sleep 2
cat >/dev/null
printf '%s\n' '{"type":"result","subtype":"success","is_error":false,"result":"{\"decision\":\"synthetic\"}"}'
FAKE
chmod +x "$fake"
printf '%s\n' '{"task":"fixture de inicializacao"}' > "$SP/request.json"
invoke() { out="$(ANTHROPIC_API_KEY=only-fake-test bash "$ROOT/hooks/dream-executor" --claude-bin "$fake" --request "$SP/request.json" --budget-usd 1 --timeout-seconds "$1" --role evaluator --model claude-fixture-20260101 2>"$SP/err")"; code=$?; }
invoke 1
assert_eq 124 "$code" 'dreaming-codex/7 prazo de um segundo encerra CLI que precisa de dois'
assert_empty "$out" 'dreaming-codex/7 timeout não inventa resposta'
invoke 5
assert_eq 0 "$code" 'dreaming-codex/7 mesma CLI conclui no prazo adequado de cinco segundos'
assert_contains "$out" synthetic 'dreaming-codex/7 resposta fictícia preservada com prazo adequado'
report
