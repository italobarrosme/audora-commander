#!/usr/bin/env bash
# baseline-verificavel/4 — snapshot da raiz: nenhum modelo ou Git mutante.
source "$(dirname "$0")/lib.sh"
. "$ROOT/tests/evals-lib.sh"
. "$ROOT/tests/evals-testlib.sh"
roda_evals() { bash "$ROOT/tests/evals.sh" --claude "$STUB" --raiz "$RZ" "$@"; }

# O git falso só fornece inventário/status. O conteúdo examinado é real e
# vive no scratchpad; nenhum init/add/commit toca o workspace ou fixtures.
mkdir -p "$SP/git-bin" "$SP/raiz/tests/evals/porta"
export AUDORA_TEST_GIT_FILES="$SP/git-files" AUDORA_TEST_GIT_STATUS="$SP/git-status"
cat > "$SP/git-bin/git" <<'EOF'
#!/usr/bin/env bash
while [ "$#" -gt 0 ]; do
  case "$1" in
    -C|-c) shift 2 ;;
    status) cat "$AUDORA_TEST_GIT_STATUS"; exit 0 ;;
    ls-files) cat "$AUDORA_TEST_GIT_FILES"; exit 0 ;;
    *) echo "git falso: comando inesperado $1" >&2; exit 2 ;;
  esac
done
exit 2
EOF
chmod +x "$SP/git-bin/git"
PATH="$SP/git-bin:$PATH"
RZ="$SP/raiz"
printf 'prompt\n' > "$RZ/tests/evals/porta/prompt.md"
printf 'dirty inicial\n' > "$RZ/rastreado.txt"
printf ' M rastreado.txt\n' > "$AUDORA_TEST_GIT_STATUS"
printf '%s\0' rastreado.txt tests/evals/porta/prompt.md > "$AUDORA_TEST_GIT_FILES"
reseta_pe
trace "$SP/trace.jsonl" 1 2 3 4
resultado "$SP/pe/r.json" "$(run 1 null 0.1 "$SP/trace.jsonl")"
printf '[ "$1" != plugin ] || printf "dirty alterado\\n" > "%s/rastreado.txt"\n' "$RZ" > "$SP/cenario.sh"
out="$(roda_evals 2>/dev/null)"; code=$?
assert_eq 3 "$code" "baseline-verificavel/4 alteração em arquivo já dirty sai 3"
assert_contains "$out" 'ISOLAMENTO VIOLADO' "baseline-verificavel/4 conteúdo mudou apesar de status idêntico"
assert_contains "$out" 'snapshot mudou: "rastreado.txt"' "baseline-verificavel/4 divergência identifica caminho sem imprimir conteúdo"
assert_eq ' M rastreado.txt' "$(git -C "$RZ" status --porcelain)" "baseline-verificavel/4 status permaneceu idêntico"
assert_eq 'dirty alterado' "$(cat "$RZ/rastreado.txt")" "baseline-verificavel/4 divergência não é desfeita para esconder efeito"

if ! declare -F repo_snapshot >/dev/null || ! declare -F repo_snapshot_compare >/dev/null; then
  ko 'baseline-verificavel/4 APIs de snapshot ausentes'
  report
  exit $?
fi

snapshot() { repo_snapshot "$RZ"; }
igual() { repo_snapshot_compare "$1" "$2" >"$SP/compare.out" 2>"$SP/compare.err"; code=$?; assert_eq 0 "$code" "$3"; }
diferente() { repo_snapshot_compare "$1" "$2" >"$SP/compare.out" 2>"$SP/compare.err"; code=$?; assert_eq 1 "$code" "$3"; }

before="$(snapshot)"; code=$?
assert_eq 0 "$code" 'baseline-verificavel/4 snapshot inicial funciona'
igual "$before" "$(snapshot)" 'baseline-verificavel/4 snapshot determinístico'
printf 'outro conteúdo\n' > "$RZ/rastreado.txt"
diferente "$before" "$(snapshot)" 'baseline-verificavel/4 conteúdo rastreado detectado'

printf 'novo\n' > "$RZ/untracked.txt"
printf '%s\0' untracked.txt >> "$AUDORA_TEST_GIT_FILES"
before="$(snapshot)"
printf 'modificado\n' > "$RZ/untracked.txt"
diferente "$before" "$(snapshot)" 'baseline-verificavel/4 untracked já existente detectado'
before="$(snapshot)"
rm "$RZ/untracked.txt"
diferente "$before" "$(snapshot)" 'baseline-verificavel/4 remoção detectada'

printf 'bin\0ario\377' > "$RZ/binário com espaço.bin"
printf 'nome com newline\n' > "$RZ/linha"$'\n'"nova.txt"
printf '%s\0' 'binário com espaço.bin' $'linha\nnova.txt' >> "$AUDORA_TEST_GIT_FILES"
before="$(snapshot)"
assert_contains "$before" 'bin\u00e1rio com espa\u00e7o.bin' 'baseline-verificavel/4 nome Unicode é representado sem mojibake'
printf 'bin\0ario\376' > "$RZ/binário com espaço.bin"
diferente "$before" "$(snapshot)" 'baseline-verificavel/4 binário, Unicode, espaço e newline funcionam'
# Inventário fora de ordem e duplicado não altera a identidade.
before="$(snapshot)"
printf '%s\0' $'linha\nnova.txt' 'binário com espaço.bin' rastreado.txt tests/evals/porta/prompt.md untracked.txt rastreado.txt > "$AUDORA_TEST_GIT_FILES"
igual "$before" "$(snapshot)" 'baseline-verificavel/4 inventário é ordenado e deduplicado'

before="$(snapshot)"
touch -t 200101010101 "$RZ/rastreado.txt"
igual "$before" "$(snapshot)" 'baseline-verificavel/4 atime/mtime não fazem parte da identidade'
if [[ "$(uname -s)" != MINGW* && "$(uname -s)" != MSYS* && "$(uname -s)" != CYGWIN* ]]; then
  before="$(snapshot)"; chmod u+x "$RZ/rastreado.txt"
  diferente "$before" "$(snapshot)" 'baseline-verificavel/4 bit executável em plataforma suportada'
else
  assert_contains "$before" '"executable_bits_supported":false' 'baseline-verificavel/4 Windows informa bit executável não verificado'
fi

if perl -e 'symlink("alvo-a", $ARGV[0]) or exit 1' "$RZ/link" 2>/dev/null; then
  printf '%s\0' link >> "$AUDORA_TEST_GIT_FILES"
  before="$(snapshot)"
  rm "$RZ/link"
  perl -e 'symlink("alvo-b", $ARGV[0]) or die $!' "$RZ/link"
  diferente "$before" "$(snapshot)" 'baseline-verificavel/4 destino de symlink sem seguir alvo'
  rm "$RZ/link"; printf 'arquivo regular\n' > "$RZ/link"
  diferente "$before" "$(snapshot)" 'baseline-verificavel/4 troca de tipo detectada'
  mkdir "$SP/fora-da-raiz"
  printf 'não ler\n' > "$SP/fora-da-raiz/segredo"
  perl -e 'symlink($ARGV[0], $ARGV[1]) or die $!' "$SP/fora-da-raiz" "$RZ/ancestral"
  printf '%s\0' ancestral/segredo >> "$AUDORA_TEST_GIT_FILES"
  out="$(snapshot 2>"$SP/snapshot.err")"; code=$?
  assert_eq 2 "$code" 'baseline-verificavel/4 ancestral symlink externo é recusado'
  assert_empty "$out" 'baseline-verificavel/4 ancestral externo não devolve hashes'
  rm "$RZ/ancestral"
  printf '%s\0' rastreado.txt tests/evals/porta/prompt.md > "$AUDORA_TEST_GIT_FILES"
else
  echo 'SKIP: criação de symlink indisponível nesta plataforma'
fi

# Junction não exige o privilégio de symlink no Windows. O alvo também fica
# no scratchpad; remover só o link antes do trap evita atravessar reparse point.
if command -v powershell.exe >/dev/null 2>&1 && command -v cygpath >/dev/null 2>&1; then
  mkdir -p "$SP/junction-target"
  printf 'não ler\n' > "$SP/junction-target/segredo"
  export AUDORA_TEST_JUNCTION="$(cygpath -w "$RZ/junction")"
  export AUDORA_TEST_JUNCTION_TARGET="$(cygpath -w "$SP/junction-target")"
  if powershell.exe -NoProfile -NonInteractive -Command '$ErrorActionPreference="Stop"; New-Item -ItemType Junction -Path $env:AUDORA_TEST_JUNCTION -Target $env:AUDORA_TEST_JUNCTION_TARGET | Out-Null' >/dev/null 2>&1; then
    printf '%s\0' junction/segredo >> "$AUDORA_TEST_GIT_FILES"
    out="$(snapshot 2>"$SP/snapshot.err")"; code=$?
    assert_eq 2 "$code" 'baseline-verificavel/4 ancestral junction externo é recusado'
    assert_empty "$out" 'baseline-verificavel/4 junction externo não devolve hashes'
    powershell.exe -NoProfile -NonInteractive -Command '[System.IO.Directory]::Delete($env:AUDORA_TEST_JUNCTION)' >/dev/null
    printf '%s\0' rastreado.txt tests/evals/porta/prompt.md > "$AUDORA_TEST_GIT_FILES"
  else
    echo 'SKIP: criação de junction indisponível nesta plataforma'
  fi
  unset AUDORA_TEST_JUNCTION AUDORA_TEST_JUNCTION_TARGET
fi

# O inventário omite untracked ignorados: não percorre o canário local.
mkdir "$RZ/.env"
before="$(snapshot)"
printf 'canário\n' > "$RZ/.env/segredo"
igual "$before" "$(snapshot)" 'baseline-verificavel/4 ignorado não é percorrido'
assert_not_contains "$before" 'canário' 'baseline-verificavel/4 dados ignorados não entram no manifesto'

repo_snapshot_compare '{}' '{}' >"$SP/compare.out" 2>"$SP/compare.err"; code=$?
assert_eq 2 "$code" 'baseline-verificavel/4 manifesto inválido é erro, não igualdade'
for invalid in \
  '{"schema_version":"1x","executable_bits_supported":false,"files":[]}' \
  '{"schema_version":"1","executable_bits_supported":false,"files":[]}' \
  '{"schema_version":true,"executable_bits_supported":false,"files":[]}' \
  '{"schema_version":1,"files":[]}' \
  '{"schema_version":1,"executable_bits_supported":false,"files":[{"path":"x","path_bytes":"78","kind":"imaginario"}]}' \
  '{"schema_version":1,"executable_bits_supported":false,"files":[{"path":"x","path_bytes":"78","kind":"file","sha256":"x","executable":null}]}' \
  '{"schema_version":1,"executable_bits_supported":false,"files":[{"path":"x","path_bytes":"79","kind":"missing"}]}'; do
  repo_snapshot_compare "$invalid" "$invalid" >"$SP/compare.out" 2>"$SP/compare.err"; code=$?
  assert_eq 2 "$code" 'baseline-verificavel/4 campos e hashes inválidos são erro'
done
printf '%s\0' '../fora' > "$AUDORA_TEST_GIT_FILES"
out="$(snapshot 2>"$SP/snapshot.err")"; code=$?
assert_eq 2 "$code" 'baseline-verificavel/4 path traversal no inventário é recusado'
assert_empty "$out" 'baseline-verificavel/4 falha não devolve manifesto parcial'
printf '%s\0' '.env/segredo' > "$AUDORA_TEST_GIT_FILES"
chmod 000 "$RZ/.env/segredo" 2>/dev/null || true
# Forçar falha de inventário funciona também no Windows/root, sem depender de chmod.
printf '#!/usr/bin/env bash\nexit 7\n' > "$SP/git-bin/git"
out="$(snapshot 2>"$SP/snapshot.err")"; code=$?
assert_eq 2 "$code" 'baseline-verificavel/4 falha do Git vira erro de snapshot'
assert_empty "$out" 'baseline-verificavel/4 erro do inventário não é snapshot vazio'

assert_no_file "$SP/chamou-claude" 'baseline-verificavel/5 nenhum modelo real executado'
report
