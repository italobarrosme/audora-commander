#!/usr/bin/env bash
# dreaming-codex/5: gate v1 sob distribuição estática, sem modelo real.
source "$(dirname "$0")/lib.sh"
case "${1-}" in
  '') publication_args=(--codex-guard-only) ;;
  --full-regression) publication_args=() ;;
  *) exit 2 ;;
esac
mkdir "$SP/framework"
cp -R "$ROOT/.claude-plugin" "$ROOT/agents" "$ROOT/hooks" "$ROOT/skills" \
  "$ROOT/templates" "$ROOT/tests" "$SP/framework/"
cp "$ROOT/install.sh" "$ROOT/install.cmd" "$SP/framework/"
out="$(bash "$SP/framework/tests/test-dream-publication.sh" "${publication_args[@]}" 2>&1)"; code=$?
printf '%s\n' "$out"
assert_eq 0 "$code" 'dreaming-codex/5: identidades Codex ou inválidas recusadas pelo gate v1'
report
