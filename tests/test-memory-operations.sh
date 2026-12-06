#!/usr/bin/env bash
# memoria-proveniente/1,/7; telemetria-local/1,/7 — integração da distribuição.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 1
# Só inspeciona regras Git no workspace; nenhum índice ou arquivo é criado.
git check-ignore --no-index -q -- .audora/traces/corpus.json
assert_eq 0 "$?" "telemetria-local/7 corpus operacional ignorado"
git check-ignore --no-index -q -- docs/audora/provenance/example.json
assert_eq 1 "$?" "memoria-proveniente/1 proveniência pode ser versionada"

# Gerar expected da própria árvore incompleta não pode torná-la completa.
pkg="$SP/package"; mkdir -p "$pkg"
cp -R "$ROOT/.claude-plugin" "$ROOT/agents" "$ROOT/hooks" "$ROOT/skills" "$ROOT/templates" "$ROOT/install.sh" "$ROOT/install.cmd" "$pkg/"
out="$(bash "$ROOT/hooks/doctor" manifest --root "$pkg" 2>"$SP/err")"; code=$?
assert_eq 0 "$code" "memoria-proveniente/7 telemetria-local/7 fixture completa aceita antes da remoção"
for path in hooks/memory-provenance hooks/trace-normalize \
  templates/memory-event-schema.json templates/memory-snapshot-schema.json \
  templates/trace-event-schema.json templates/trace-manifest-schema.json \
  templates/trace-policy.json skills/memory/references/proveniencia.md \
  hooks/memory-store templates/memory-transaction-schema.json \
  skills/memory/references/transacoes.md hooks/dream hooks/dream-executor \
  templates/dream-run-schema.json templates/dream-finding-schema.json \
  templates/dream-proposal-schema.json templates/dream-policy.json \
  hooks/dream-publication-lib.pl templates/dream-evaluation-schema.json \
  templates/dream-evaluation-profile.json \
  templates/dream-pilot-plan-schema.json \
  hooks/dream-codex hooks/dream-codex.mjs hooks/dream-codex-profile.pl \
  templates/dream-codex-profile.json templates/dream-run-codex-schema.json \
  templates/dream-pilot-codex-schema.json templates/dream-evaluation-codex-schema.json \
  hooks/session-review templates/session-review-selection-schema.json \
  templates/session-review-preview-schema.json skills/memory/references/session-review.md \
  templates/session-review-drafts-schema.json templates/session-review-proposals-schema.json \
  hooks/session-review-codex hooks/session-review-codex.mjs \
  templates/session-review-codex-request-schema.json templates/session-review-codex-run-schema.json \
  agents/curador.md skills/memory/references/dreaming.md \
  hooks/cleanup-managed templates/memory-policy.json \
  skills/memory/references/permissoes.md; do
  if [ -f "$pkg/$path" ]; then mv "$pkg/$path" "$SP/held"; fi
  out="$(bash "$ROOT/hooks/doctor" manifest --root "$pkg" 2>"$SP/err")"; code=$?
  assert_eq 2 "$code" "memoria-proveniente/7 telemetria-local/7 distribuição requer $path"
  identified="$(perl -MJSON::PP -0777 -e 'my$p=shift;my$d=decode_json(join"",<STDIN>);print scalar grep{($_->{code}//"") eq "missing_required_file"&&($_->{path}//"") eq $p}@{$d->{diagnostics}//[]}' "$path" <<< "$out")"
  assert_eq 1 "$identified" "memoria-proveniente/7 telemetria-local/7 ausência exata identificada"
  if [ -f "$SP/held" ]; then mv "$SP/held" "$pkg/$path"; fi
done
report
