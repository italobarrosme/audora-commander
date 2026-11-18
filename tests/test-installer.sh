#!/usr/bin/env bash
# distribuicao-verificavel/4,/5,/7 — CLI e destinos sempre falsos/em fixture.
source "$(dirname "$0")/lib.sh"
unset BASH_ENV ENV

package="$SP/pacote com espaço-ação"
mkdir -p "$package" "$SP/bin" "$SP/install-tmp"
for part in .claude-plugin agents hooks skills templates install.cmd install.sh; do
  cp -R "$ROOT/$part" "$package/" || exit 1
done
export AUDORA_INSTALL_TEST_LOG="$SP/cli.log"
cat > "$SP/bin/claude" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$AUDORA_INSTALL_TEST_LOG"
case "$*" in
  'plugin marketplace add '*) exit "${AUDORA_MARKETPLACE_EXIT:-0}" ;;
  'plugin install '*) exit "${AUDORA_PLUGIN_EXIT:-0}" ;;
  *) exit 99 ;;
esac
SH
cp "$SP/bin/claude" "$SP/bin/claude.exe"
chmod +x "$SP/bin/claude" "$SP/bin/claude.exe"
export PATH="$SP/bin:$PATH"
if [ "$(command -v claude)" != "$SP/bin/claude" ]; then
  ko 'distribuicao-verificavel/7 CLI falsa deve ser a única chamada'
  report; exit 1
fi

run_install() {
  rm -f "$AUDORA_INSTALL_TEST_LOG"
  out="$(TMPDIR="$SP/install-tmp" bash "$package/install.sh" "$@" 2>&1)"; code=$?
}

export AUDORA_MARKETPLACE_EXIT=7 AUDORA_PLUGIN_EXIT=0
run_install
assert_eq 7 "$code" 'distribuicao-verificavel/4 marketplace exit 7 preservado'
assert_eq 1 "$(wc -l < "$AUDORA_INSTALL_TEST_LOG" | tr -d ' ')" 'distribuicao-verificavel/4 não instala após marketplace falhar'
assert_not_contains "$out" 'Instalação concluída' 'distribuicao-verificavel/4 falha sem sucesso enganoso'

# Falha de cleanup não pode trocar o erro primário por exit 1.
mkdir "$SP/fail-clean"
printf '#!/usr/bin/env bash\nexit 1\n' > "$SP/fail-clean/rm"
chmod +x "$SP/fail-clean/rm"
rm -f "$AUDORA_INSTALL_TEST_LOG"
out="$(TMPDIR="$SP/install-tmp" PATH="$SP/fail-clean:$PATH" bash "$package/install.sh" 2>&1)"; code=$?
assert_eq 7 "$code" 'distribuicao-verificavel/4 cleanup com falha preserva erro primário 7'

export AUDORA_MARKETPLACE_EXIT=0 AUDORA_PLUGIN_EXIT=7
run_install
assert_eq 7 "$code" 'distribuicao-verificavel/4 plugin exit 7 preservado'
assert_not_contains "$out" 'Instalação concluída' 'distribuicao-verificavel/4 plugin falhou sem sucesso'

export AUDORA_PLUGIN_EXIT=0
run_install
assert_eq 0 "$code" 'distribuicao-verificavel/5 CLI 0 sem destino continua compatível'
assert_contains "$out" 'Integridade do destino não verificada' 'distribuicao-verificavel/5 não presume destino'
assert_not_contains "$out" 'hooks ativos' 'distribuicao-verificavel/3 não afirma integração'

for args in unknown missing; do
  if [ "$args" = unknown ]; then run_install --opcao-inexistente; else run_install --verify-path; fi
  assert_eq 3 "$code" 'distribuicao-verificavel/5 argumento inválido sai 3'
  assert_no_file "$AUDORA_INSTALL_TEST_LOG" 'distribuicao-verificavel/7 argumento inválido não chama CLI'
done

rm -f "$AUDORA_INSTALL_TEST_LOG"
out="$(TMPDIR="$package/hooks" bash "$package/install.sh" 2>&1)"; code=$?
assert_eq 3 "$code" 'distribuicao-verificavel/4 temporário dentro do inventário é configuração inválida'
assert_no_file "$AUDORA_INSTALL_TEST_LOG" 'distribuicao-verificavel/7 temporário inseguro não chama CLI'

cp "$package/skills/memory/references/bootstrap.md" "$SP/bootstrap.md"
rm "$package/skills/memory/references/bootstrap.md"
run_install
assert_eq 2 "$code" 'distribuicao-verificavel/4 fonte incompleta é recusada'
assert_no_file "$AUDORA_INSTALL_TEST_LOG" 'distribuicao-verificavel/4 preflight impede CLI'
cp "$SP/bootstrap.md" "$package/skills/memory/references/bootstrap.md"

target="$SP/destino com espaço-ação"
mkdir -p "$target"
for part in .claude-plugin agents hooks skills templates install.cmd install.sh; do cp -R "$package/$part" "$target/" || exit 1; done
run_install --verify-path "$target"
assert_eq 0 "$code" 'distribuicao-verificavel/5 destino íntegro passa'
assert_contains "$out" 'Integridade estrutural do destino verificada' 'distribuicao-verificavel/5 resultado estrutural explícito'
assert_contains "$out" 'Integração com o harness não verificada' 'distribuicao-verificavel/3 integridade não prova integração'

printf '\n# drift\n' >> "$target/skills/memory/SKILL.md"
run_install --verify-path "$target"
assert_eq 2 "$code" 'distribuicao-verificavel/5 drift mesma versão falha após CLI'
assert_not_contains "$out" 'Integridade estrutural do destino verificada' 'distribuicao-verificavel/5 drift não gera sucesso'
mkdir -p "$SP/docs-only/docs"
run_install --verify-path "$SP/docs-only"
assert_eq 2 "$code" 'distribuicao-verificavel/5 cache só docs é recusado'

# Wrapper em cópia separada; backend falso nunca executa CLI/doctor real.
wrapper="$SP/wrapper com espaço-ação"
mkdir -p "$wrapper"
cp "$ROOT/install.cmd" "$wrapper/install.cmd"
cat > "$wrapper/install.sh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$(dirname "$0")/args"
exit "${AUDORA_WRAPPER_EXIT:-7}"
SH
case "$(uname -s)" in
  MINGW*|MSYS*)
    cp "$package/skills/memory/SKILL.md" "$target/skills/memory/SKILL.md"
    rm -f "$AUDORA_INSTALL_TEST_LOG"
    export AUDORA_INSTALL_FLOW_CMD="$(cygpath -w "$package/install.cmd")"
    export AUDORA_INSTALL_TARGET="$(cygpath -w "$target")"
    powershell.exe -NoProfile -NonInteractive -Command \
      '$ErrorActionPreference="Stop"; & $env:AUDORA_INSTALL_FLOW_CMD --verify-path $env:AUDORA_INSTALL_TARGET; exit $LASTEXITCODE' >"$SP/flow.out" 2>"$SP/flow.err"
    code=$?
    assert_eq 0 "$code" 'distribuicao-verificavel/5 CMD completo verifica destino com CLI falsa'
    assert_contains "$(cat "$SP/flow.out")" 'Integridade estrutural do destino verificada' 'distribuicao-verificavel/5 preflight e postflight nativos completos'
    assert_eq 2 "$(wc -l < "$AUDORA_INSTALL_TEST_LOG" | tr -d ' ')" 'distribuicao-verificavel/7 somente as duas chamadas falsas esperadas'
    export AUDORA_INSTALL_WRAPPER="$(cygpath -w "$wrapper/install.cmd")"
    export AUDORA_INSTALL_TARGET="$(cygpath -w "$target")" AUDORA_WRAPPER_EXIT=7
    powershell.exe -NoProfile -NonInteractive -Command \
      '$ErrorActionPreference="Stop"; & $env:AUDORA_INSTALL_WRAPPER --verify-path $env:AUDORA_INSTALL_TARGET; exit $LASTEXITCODE' >"$SP/wrapper.out" 2>"$SP/wrapper.err"
    code=$?
    assert_eq 7 "$code" 'distribuicao-verificavel/4 CMD real preserva exit 7'
    assert_contains "$(cat "$wrapper/args")" '--verify-path' 'distribuicao-verificavel/5 CMD encaminha opção'
    assert_contains "$(cat "$wrapper/args")" 'destino com espaço-ação' 'distribuicao-verificavel/5 CMD preserva espaço/Unicode'
    ;;
  *) echo 'SKIP: wrapper CMD nativo (plataforma POSIX)' ;;
esac
AUDORA_WRAPPER_EXIT=7 bash "$wrapper/install.cmd" --verify-path "$target" >"$SP/wrapper-unix.out" 2>"$SP/wrapper-unix.err"; code=$?
assert_eq 7 "$code" 'distribuicao-verificavel/4 ramo shell preserva exit'
assert_contains "$(cat "$wrapper/args")" '--verify-path' 'distribuicao-verificavel/5 ramo shell encaminha opção'
assert_contains "$(cat "$wrapper/args")" "$target" 'distribuicao-verificavel/5 ramo shell encaminha destino'
unset AUDORA_MARKETPLACE_EXIT AUDORA_PLUGIN_EXIT AUDORA_WRAPPER_EXIT
report
