#!/usr/bin/env bash
# E8 manual: contrato offline por padrao; chamadas reais somente opt-in explicito.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
export AUDORA_DREAM_EVAL_ROOT="$(cd "$here/.." && pwd)"
for ((i=1; i<=$#; i++)); do
  if [ "${!i}" = --provider ]; then
    next=$((i+1))
    if [ "${!next-}" = codex ]; then
      exec bash "$here/dream-evals-codex.sh" "$@"
    fi
  fi
done
exec bash "$here/dream-evals-lib.sh" "$@"
