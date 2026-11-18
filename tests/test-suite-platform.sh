#!/usr/bin/env bash
# baseline-verificavel/3 — launcher Windows real, sempre com suite falsa.
source "$(dirname "$0")/lib.sh"

assert_file "$ROOT/tests/run.cmd" "baseline-verificavel/3 launcher Windows existe"
if [ ! -f "$ROOT/tests/run.cmd" ]; then report; exit $?; fi

case "$(uname -s)" in
  MINGW*|MSYS*) ;;
  *) echo 'SKIP: baseline-verificavel/3 execucao nativa do launcher Windows (ambiente Unix)'; report; exit $? ;;
esac
if ! command -v cygpath >/dev/null 2>&1 || ! command -v powershell.exe >/dev/null 2>&1; then
  ko 'baseline-verificavel/3 Windows requer cygpath e PowerShell para testar cmd nativo'
  report; exit $?
fi

# Nao copiar run.sh real: ele descobriria este teste e criaria recursao.
suite="$SP/projeto com espaco e acao-ção"
mkdir -p "$suite/tests"
cp "$ROOT/tests/run.cmd" "$suite/tests/run.cmd"
cat > "$suite/tests/run.sh" <<'SH'
#!/usr/bin/env bash
printf 'fixture-suite\n'
printf 'called\n' > "$(dirname "$0")/called"
exit "${AUDORA_LAUNCH_EXIT:-0}"
SH
suite_win="$(cygpath -w "$suite/tests/run.cmd")"
bash_win="$(cygpath -w "$BASH")"

# A variavel leva o caminho como dado para PowerShell; nao interpolar comando.
launch() {
  local override="$1" child_exit="$2"
  rm -f "$suite/tests/called"
  (
    unset AUDORA_TEST_BASH
    [ "$override" = default ] || export AUDORA_TEST_BASH="$override"
    export AUDORA_LAUNCH_FIXTURE="$suite_win" AUDORA_LAUNCH_EXIT="$child_exit"
    powershell.exe -NoProfile -NonInteractive -Command \
      '$ErrorActionPreference="Stop"; & $env:AUDORA_LAUNCH_FIXTURE; exit $LASTEXITCODE'
  ) >"$SP/launcher.out" 2>"$SP/launcher.err"
  code=$?; out="$(tr -d '\r' < "$SP/launcher.out")"; err="$(tr -d '\r' < "$SP/launcher.err")"
}

for rc in 0 1 7; do
  launch "$bash_win" "$rc"
  assert_eq "$rc" "$code" "baseline-verificavel/3 preserva exit $rc do filho"
  assert_eq fixture-suite "$out" "baseline-verificavel/3 executa suite falsa, caminho com espaco/Unicode"
  assert_empty "$err" "baseline-verificavel/3 override Git Bash valido sem erro"
  assert_file "$suite/tests/called" "baseline-verificavel/3 suite falsa foi executada"
done

launch default 0
assert_eq 0 "$code" "baseline-verificavel/3 descobre Git Bash sem override"
assert_eq fixture-suite "$out" "baseline-verificavel/3 descoberta executa suite falsa"

launch "$(cygpath -w "$SP/ausente/bash.exe")" 0
assert_eq 3 "$code" "baseline-verificavel/3 override inexistente sai 3"
assert_contains "$err" 'run.cmd: Git Bash ausente ou incompativel' "baseline-verificavel/3 diagnostico de runtime"
assert_no_file "$suite/tests/called" "baseline-verificavel/3 runtime ausente nao roda suite"

# Um wrapper simula a resposta de um runtime Linux/WSL sem iniciar WSL real.
# Exit 0 sozinho nao prova capacidade; o marcador do probe precisa corresponder.
cat > "$SP/bash-wsl.cmd" <<'CMD'
@echo off
echo Linux
exit /b 0
CMD
launch "$(cygpath -w "$SP/bash-wsl.cmd")" 0
assert_eq 3 "$code" "baseline-verificavel/3 runtime Linux/WSL incompativel sai 3"
assert_contains "$err" 'run.cmd: Git Bash ausente ou incompativel' "baseline-verificavel/3 Linux/WSL tem diagnostico"
assert_no_file "$suite/tests/called" "baseline-verificavel/3 Linux/WSL nao executa suite"

report
