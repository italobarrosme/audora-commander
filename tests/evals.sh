#!/usr/bin/env bash
# Evals de comportamento do plugin. MANUAL e PAGO — fica fora do tests/run.sh.
# Uso: bash tests/evals.sh [--completo [--runs <n>]] [--caso <nome>]... [--teto <usd>] [--modelo <m>]
#                          [--mutar <regra-id> [--runs <n>]]   (--runs: runs por braço no --completo ou na mutação)
#                          [--traces <dir>] [--claude <bin>] [--raiz <dir>] [--timeout-run <s>]
# Exit: 0 tudo passou · 1 reprovou · 2 teto · 3 erro de infra/recusado/isolamento · 4 uso.
set -uo pipefail
. "$(dirname "$0")/evals-lib.sh"

uso() { echo "evals: $1" >&2; exit 4; }

completo=0; pedidos=(); teto=10; modelo=sonnet; mutar=""; runs=""
claude=""; raiz=""; timeout_run=900; traces=""
while [ $# -gt 0 ]; do
  case "$1" in
    --completo) completo=1; shift; continue ;;
    --caso|--teto|--modelo|--mutar|--runs|--traces|--claude|--raiz|--timeout-run)
      [ $# -ge 2 ] || uso "$1 sem valor" ;;
    *) uso "opção desconhecida: $1" ;;
  esac
  case "$1" in
    --caso) pedidos+=("$2") ;;
    --teto) teto="$2" ;;
    --modelo) modelo="$2" ;;
    --mutar) mutar="$2" ;;
    --runs) runs="$2" ;;
    --traces) traces="$2" ;;
    --claude) claude="$2" ;;
    --raiz) raiz="$2" ;;
    --timeout-run) timeout_run="$2" ;;
  esac
  shift 2
done

[[ "$teto" =~ ^[0-9]+(\.[0-9]+)?$ ]] && awk -v t="$teto" 'BEGIN{exit !(t > 0)}' \
  || uso "--teto inválido ('$teto')"
[ -z "$runs" ] || [ -n "$mutar" ] || [ "$completo" -eq 1 ] || uso "--runs só vale com --mutar ou --completo"
[ -z "$runs" ] || [[ "$runs" =~ ^[1-9][0-9]*$ ]] || uso "--runs inválido ('$runs')"
[[ "$timeout_run" =~ ^[1-9][0-9]*$ ]] || uso "--timeout-run inválido ('$timeout_run')"
if [ -n "$traces" ]; then
  mkdir -p "$traces" 2>/dev/null || uso "--traces inválido ('$traces')"
  TRACES="$(cd "$traces" && pwd)"
fi
[ -n "$raiz" ] || raiz="$(cd "$(dirname "$0")/.." && pwd)"
[ -d "$raiz" ] || uso "--raiz inexistente ('$raiz')"

carrega_env "$raiz/.env"

# casos da rodada: os pedidos (validados) ou todos
declare -A tipo_de=()
todos=()
while IFS=$'\t' read -r n t; do
  [ -n "$n" ] || continue
  tipo_de["$n"]="$t"; todos+=("$n")
done < <(lista_casos "$raiz")
for p in "${pedidos[@]}"; do [ -n "${tipo_de[$p]+x}" ] || uso "caso desconhecido: $p"; done
casos=("${todos[@]}")
[ "${#pedidos[@]}" -eq 0 ] || casos=("${pedidos[@]}")

reg=""; copia=""
trap 'rm -rf "$reg" "$reg.2" "$copia" "$copia.err"' EXIT

# mutação: valida a regra e prepara a cópia mutada ANTES de qualquer saída
if [ -n "$mutar" ]; then
  linha="$(busca_mutacao "$raiz" "$mutar")" || uso "regra desconhecida: $mutar"
  IFS=$'\x1f' read -r mcaso marq mini mfim <<< "${linha//$'\t'/$'\x1f'}"
  [ -n "${tipo_de[$mcaso]+x}" ] || uso "mutação inválida: caso $mcaso inexistente"
  [ -f "$raiz/$marq" ] || uso "mutação inválida: arquivo $marq inexistente"
  copia="$(mktemp -d)"
  copia_plugin "$raiz" "$copia"
  mlinhas="$(aplica_mutacao "$copia/$marq" "$mini" "$mfim" 2>"$copia.err")" \
    || uso "mutação inválida: $(cat "$copia.err") em $marq"
  runs="${runs:-3}"
fi

modo="modo rápido"; [ "$completo" -eq 0 ] || modo="modo completo"
[ -z "$mutar" ] || modo="mutação"
echo "evals: $modo · modelo $modelo · teto US\$ $(awk -v t="$teto" 'BEGIN{printf "%.2f", t}')"

# pré-checagem do claude: ausente ou abaixo da mínima → todo caso vira erro de infra
infra=""
if [ -z "$claude" ]; then claude="$(acha_claude)"; [ -n "$claude" ] || infra="claude ausente (claude)"; fi
if [ -z "$infra" ] && [ ! -f "$claude" ] && ! command -v "$claude" >/dev/null 2>&1; then
  infra="claude ausente ($claude)"
fi
if [ -z "$infra" ]; then
  versao="$("$claude" --version 2>/dev/null | awk 'NR==1{print $1}')"
  if ! [[ "$versao" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then infra="claude --version sem versão"
  elif ! versao_ok "$versao" "$VERSAO_MINIMA"; then infra="claude $versao abaixo da mínima $VERSAO_MINIMA"
  fi
fi

# roda_plugin_eval <caso> <alvo> <runs> <ablation> <restante> — registros de run
# (ver evals-lib.sh); a invocação que não produz JSON utilizável vira erro de infra
roda_plugin_eval() {
  local caso="$1" alvo="$2" tmp rc pr ps linha
  tmp="$(mktemp -d)"
  "$claude" plugin eval "$alvo" --eval-dir tests/evals --case "$caso" --runs "$3" --ablation "$4" \
    --threshold 0 --trust-plugin --scaffold --allow-tools Write Edit --model "$modelo" \
    --keep-temp --no-publish --max-cost-usd "$5" --json "$tmp/r.json" --output-dir "$tmp/out" \
    </dev/null >"$tmp/stdout" 2>"$tmp/stderr"
  rc=$?
  linha="$(tr -d '\r' < "$tmp/stderr" | grep -m1 -v '^[[:space:]]*$')"
  if ! le_resultado "$tmp/r.json" >/dev/null 2>&1; then
    printf -- '-\tinfra\t0\t0\tplugin eval saiu %s: %s\n' "$rc" "$linha"
  else
    pr="$(motivo_parcial "$tmp/r.json")"
    ps="$(plugins_suite "$tmp/r.json")"
    [ "$ps" = "$PLUGIN" ] || printf -- '-\trecusado\t0\t0\tplugins carregados %s\n' "${ps:-(nenhum)}"
    registros_plugin_eval "$tmp/r.json" "$caso"
    case "$pr" in
      "") [ "$rc" -eq 0 ] || printf -- '-\tinfra\t0\t0\tplugin eval saiu %s: %s\n' "$rc" "$linha" ;;
      auth_failed) printf -- '-\tinfra\t0\t0\tsem autenticação\n' ;;
      cost_ceiling) printf -- '-\tteto\t0\t0\t\n' ;;
      *) printf -- '-\tinfra\t0\t0\tplugin eval parcial: %s\n' "$pr" ;;
    esac
  fi
  rm -rf "$tmp"
}

# GNU timeout (como no tests/run.sh); o timeout.exe do Windows conta como ausente
lim=(timeout -k 5 "$timeout_run")
timeout --version >/dev/null 2>&1 || lim=()
winpath() { if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else printf '%s' "$1"; fi; }

# roda_harness <caso> <braço> <alvo> <restante> — 1 run do caso harness num
# workspace temporário (fixture + HOME/config/TEMP próprios, ambiente zerado);
# imprime o registro do run (ver evals-lib.sh)
roda_harness() {
  local caso="$1" b="$2" alvo="$3" ws rc pd=() envs v
  ws="$(mktemp -d)"; mkdir -p "$ws/cwd" "$ws/home" "$ws/config" "$ws/tmp"
  ( cd "$ws/cwd" && bash "$alvo/tests/evals/$caso/fixture.sh" ) >"$ws/fixture.log" 2>&1
  rc=$?
  if [ "$rc" -ne 0 ]; then
    printf '%s\tinfra\t0\t0\tfixture saiu %s\n' "$b" "$rc"; rm -rf "$ws"; return
  fi
  [ "$b" = sem ] || pd=(--plugin-dir "$alvo")
  # o claude acha o CLAUDE.md global pela API do SO, ignorando HOME/USERPROFILE:
  # só CLAUDE_CODE_DISABLE_CLAUDE_MDS corta (as skills do --plugin-dir seguem)
  envs=(PATH="$PATH" HOME="$ws/home" USERPROFILE="$(winpath "$ws/home")"
        TEMP="$(winpath "$ws/tmp")" TMP="$(winpath "$ws/tmp")" CLAUDE_CONFIG_DIR="$(winpath "$ws/config")"
        CLAUDE_CODE_DISABLE_CLAUDE_MDS=1)
  for v in SYSTEMROOT COMSPEC CLAUDE_CODE_OAUTH_TOKEN ANTHROPIC_API_KEY; do
    [ -n "${!v-}" ] && [ "${!v}" != "$PLACEHOLDER" ] && envs+=("$v=${!v}")
  done
  # /usr/bin/env por caminho: o `env` do PATH pode não ser o coreutils
  ( cd "$ws/cwd" && /usr/bin/env -i "${envs[@]}" "${lim[@]}" "$claude" -p "$(tr -d '\r' < "$alvo/tests/evals/$caso/harness.md")" \
      "${pd[@]}" --model "$modelo" --output-format stream-json --verbose --max-budget-usd "$4" \
      --permission-mode dontAsk --strict-mcp-config --no-session-persistence \
      --allowedTools Read Glob Grep Skill TodoWrite "Edit(./**)" "Write(./**)" Bash \
  ) </dev/null >"$ws/stream.jsonl" 2>"$ws/err"
  rc=$?
  analisa_stream "$ws/stream.jsonl" "$b" "$rc" "$timeout_run"
  guarda_trace "$ws/stream.jsonl" "$caso" "$b"
  rm -rf "$ws"
}

# roda_caso_harness <caso> <alvo> <braços> <runs> — registros de todos os runs;
# para no 1º run que atinge o teto (gasto da rodada + do caso >= teto)
roda_caso_harness() {
  local caso="$1" alvo="$2" b i r gasto_caso=0 restante
  if ! token_ok; then
    printf -- '-\trecusado\t0\t0\tsem CLAUDE_CODE_OAUTH_TOKEN nem ANTHROPIC_API_KEY (rode claude setup-token)\n'; return
  fi
  for b in $3; do
    for ((i=1; i<=$4; i++)); do
      restante="$(awk -v t="$teto" -v g="$GASTO" -v c="$gasto_caso" 'BEGIN { printf "%.4f", t - g - c }')"
      if awk -v r="$restante" 'BEGIN { exit !(r <= 0) }'; then printf '%s\tteto\t0\t0\t\n' "$b"; return; fi
      r="$(roda_harness "$caso" "$b" "$alvo" "$restante")"
      printf '%s\n' "$r"
      gasto_caso="$(soma "$gasto_caso" "$(printf '%s' "$r" | cut -f3)")"
      [ "$(printf '%s' "$r" | cut -f2)" != teto ] || return
    done
  done
}

# A raiz mantém status e snapshot de conteúdo/tipo/modo. Ignorados não entram
# no manifesto; nenhum arquivo é restaurado para esconder uma divergência.
recusa=""
antes="$(git -C "$raiz" status --porcelain 2>/dev/null)" \
  || recusa="raiz fora de um repo git (sem como conferir o git status)"
snapshot_antes=""
if [ -z "$recusa" ] && ! snapshot_antes="$(repo_snapshot "$raiz" 2>/dev/null)"; then
  recusa="snapshot da raiz indisponível (sem como conferir conteúdo e tipos)"
fi

# confere_repo — erro de leitura também viola isolamento, nunca vira igualdade
confere_repo() {
  [ -z "$recusa" ] || return 0
  local depois snapshot_depois div rc
  if ! depois="$(git -C "$raiz" status --porcelain 2>/dev/null)"; then
    ISOLAMENTO_VIOLADO=1
    echo 'ISOLAMENTO VIOLADO · git status indisponível'
  elif ! div="$(confere_git "$antes" "$depois")"; then
    ISOLAMENTO_VIOLADO=1
    echo "ISOLAMENTO VIOLADO · git status mudou: $div"
  elif ! snapshot_depois="$(repo_snapshot "$raiz" 2>/dev/null)"; then
    ISOLAMENTO_VIOLADO=1
    echo 'ISOLAMENTO VIOLADO · snapshot indisponível'
  else
    div="$(repo_snapshot_compare "$snapshot_antes" "$snapshot_depois")"; rc=$?
    if [ "$rc" -ne 0 ]; then
      ISOLAMENTO_VIOLADO=1
      if [ "$rc" -eq 1 ]; then echo "ISOLAMENTO VIOLADO · snapshot mudou: $div"
      else echo 'ISOLAMENTO VIOLADO · snapshot inválido'; fi
    fi
  fi
}
# soma_registros <registros> — acumula custo e tokens no total da rodada
soma_registros() {
  acumula "$(awk -F'\t' '{ s += $3 } END { printf "%.10g", s+0 }' "$1")" "$(awk -F'\t' '{ s += $4 } END { print s+0 }' "$1")"
}
# roda_variante <alvo> — os runs do caso mutado com o plugin em <alvo>
roda_variante() {
  case "${tipo_de[$mcaso]}" in
    plugin-eval) roda_plugin_eval "$mcaso" "$1" "$runs" none "$(awk -v t="$teto" -v g="$GASTO" 'BEGIN { printf "%.4f", t - g }')" ;;
    harness) roda_caso_harness "$mcaso" "$1" com "$runs" ;;
  esac
}

reg="$(mktemp)"

# mutação: o caso com a skill original (com) e com a cópia sem a regra (sem).
# Relatório: o humano decide o corte — sai 0 mesmo "sem efeito".
if [ -n "$mutar" ]; then
  echo "mutação $mutar · caso $mcaso · $marq ($mlinhas)"
  : > "$reg.2"
  if [ -n "$recusa" ]; then printf -- '-\trecusado\t0\t0\t%s\n' "$recusa" > "$reg"
  elif [ -n "$infra" ]; then printf -- '-\tinfra\t0\t0\t%s\n' "$infra" > "$reg"
  else
    roda_variante "$raiz" > "$reg"; soma_registros "$reg"
    if motivo_de teto "$reg" >/dev/null || awk -v t="$teto" -v g="$GASTO" 'BEGIN { exit !(g >= t) }'; then
      printf -- 'sem\tteto\t0\t0\t\n' > "$reg.2"
    else
      roda_variante "$copia" | awk -F'\t' -v OFS='\t' '$1 == "com" { $1 = "sem" } 1' > "$reg.2"
      soma_registros "$reg.2"
    fi
  fi
  cat "$reg.2" >> "$reg"
  relatorio_mutacao "$mcaso" "$reg"; code=$?
  echo "custo: US\$ $(usd "$GASTO") · tokens $TOKENS"
  confere_repo
  [ "$ISOLAMENTO_VIOLADO" -eq 0 ] || code=3
  exit "$code"
fi

for caso in "${casos[@]}"; do
  if [ -n "$recusa" ]; then
    printf -- '-\trecusado\t0\t0\t%s\n' "$recusa" > "$reg"; agrega_caso "$caso" "$reg" "$completo"; continue
  fi
  if [ -n "$infra" ]; then registra_infra "$caso" "$infra" 0 0; continue; fi
  # teto: atingido (gasto >= teto ou o host parou por custo) → o caso nem é invocado
  if [ "$TETO_ATINGIDO" -eq 1 ] || awk -v t="$teto" -v g="$GASTO" 'BEGIN { exit !(g >= t) }'; then
    printf -- '-\tteto\t0\t0\t\n' > "$reg"; agrega_caso "$caso" "$reg" "$completo"; continue
  fi
  restante="$(awk -v t="$teto" -v g="$GASTO" 'BEGIN { printf "%.4f", t - g }')"
  case "${tipo_de[$caso]}:$completo" in
    plugin-eval:1) roda_plugin_eval "$caso" "$raiz" "${runs:-3}" with-without "$restante" ;;
    plugin-eval:0) roda_plugin_eval "$caso" "$raiz" 1 none "$restante" ;;
    harness:1) roda_caso_harness "$caso" "$raiz" "com sem" "${runs:-3}" ;;
    harness:0) roda_caso_harness "$caso" "$raiz" com 1 ;;
  esac > "$reg"
  agrega_caso "$caso" "$reg" "$completo"
done

confere_repo

linha_total
exit "$(exit_rodada)"
