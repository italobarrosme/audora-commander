#!/usr/bin/env bash
# guarda-leitura — leitura inteira de arquivo com mais de 200 linhas é recusada.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 1
HOOK="$ROOT/hooks/leitura-guard"

# js <texto> — string JSON (bytes UTF-8 preservados)
js() { T="$1" perl -MJSON::PP -e 'print JSON::PP->new->allow_nonref->encode($ENV{T})'; }
# linhas <n> <arquivo> [sem-fim] — n linhas; sem-fim = última sem \n
linhas() {
  mkdir -p "$(dirname "$2")"
  N="$1" S="${3:-}" perl -e 'my $t = join "", map { "linha $_\n" } 1..$ENV{N}; chomp $t if $ENV{S}; print $t' > "$2"
}
# lg_raw <payload> — out (stdout), err e code do hook
lg_raw() { out="$(printf '%s' "$1" | bash "$HOOK" 2>"$SP/err")"; code=$?; err="$(cat "$SP/err")"; }
# lg <tool_name> <tool_input JSON> <cwd>
lg() { lg_raw "{\"tool_name\":\"$1\",\"tool_input\":$2,\"cwd\":$(js "$3")}"; }
lr() { lg Read "{\"file_path\":$(js "$1")${2:-}}" "$P"; }
# razao — permissionDecisionReason em UTF-8; vazio se não for um deny bem formado
razao() {
  printf '%s' "$out" | perl -MJSON::PP -MEncode -0777 -ne '
    my $d = eval { decode_json($_) } or next; my $h = $d->{hookSpecificOutput} // {};
    print encode("UTF-8", $h->{permissionDecisionReason} // "")
      if ($h->{hookEventName} // "") eq "PreToolUse" && ($h->{permissionDecision} // "") eq "deny"'
}
passa()  { assert_eq 0 "$code" "$1 → exit 0"; assert_empty "$out" "$1 passa"; assert_empty "$err" "$1 calado"; }
recusa() { assert_eq 0 "$code" "$1 → exit 0"; assert_contains "$(razao)" 'leitura-guard: leitura inteira recusada' "$1 recusado"; assert_empty "$err" "$1 stderr calado"; }
DICA="Leia só o trecho: use o caminho:linha do mapa do plano ou busque o símbolo e peça a faixa (Read: offset/limit; bash: sed -n '1,120p' arquivo; PowerShell: Get-Content arquivo | Select-Object -Skip 80 -First 60)."

P="$SP/proj com espaço-ação"; mkdir -p "$P"; printf 'memory-schema: 1\n# MEMORY\n' > "$P/MEMORY.md"
linhas 412 "$P/g.ts"

# --- Read: recusa e mensagem (/1, /2) ---
lr "$P/g.ts"; recusa "guarda-leitura/1 Read inteiro"
assert_eq "leitura-guard: leitura inteira recusada — $P/g.ts (412 linhas; limite 200). $DICA" "$(razao)" "guarda-leitura/2 mensagem exata"
[[ "$out" == *[!\ -~]* ]] && ko "guarda-leitura/2 saída só ASCII (acento via \\u)" || ok

# --- faixa explícita (/3) ---
lr "$P/g.ts" ',"offset":1'; passa "guarda-leitura/3 offset"
lr "$P/g.ts" ',"limit":2000'; passa "guarda-leitura/3 limit maior que o arquivo"
lr "$P/g.ts" ',"offset":10,"limit":50'; passa "guarda-leitura/3 offset e limit"
lr "$P/g.ts" ',"offset":null'; recusa "guarda-leitura/3 offset nulo não é faixa"

# --- limite (/4) ---
linhas 200 "$P/l200"; lr "$P/l200"; passa "guarda-leitura/4 200 linhas"
linhas 200 "$P/l200s" x; lr "$P/l200s"; passa "guarda-leitura/4 200 linhas sem fim de linha"
linhas 201 "$P/l201"; lr "$P/l201"; assert_contains "$(razao)" '(201 linhas;' "guarda-leitura/4 201 linhas"
linhas 201 "$P/l201s" x; lr "$P/l201s"; assert_contains "$(razao)" '(201 linhas;' "guarda-leitura/4 201 linhas sem fim de linha"
perl -e 'print "x\r\n" x 412' > "$P/crlf.ts"; lr "$P/crlf.ts"; assert_contains "$(razao)" '(412 linhas;' "guarda-leitura/4 CRLF"
: > "$P/vazio"; lr "$P/vazio"; passa "guarda-leitura/4 arquivo vazio"

# --- isentos (/7) ---
linhas 412 "$P/docs/audora/planos/x.md"; lr "$P/docs/audora/planos/x.md"; passa "guarda-leitura/7 docs/audora"
linhas 412 "$P/src/docs/audora/x.ts"; lr "$P/src/docs/audora/x.ts"; recusa "guarda-leitura/7 docs/audora fora da raiz não isenta"
lr "$P/docs/audora/../../g.ts"; recusa "guarda-leitura/7 .. não fura a isenção"
PG="$SP/plug"; mkdir -p "$PG/hooks"; printf 'memory-schema: 1\n' > "$PG/MEMORY.md"; linhas 412 "$PG/skills/x/SKILL.md"
lr "$PG/skills/x/SKILL.md"; recusa "guarda-leitura/7 controle: mesma pasta sem ser o plugin"
[ -f "$HOOK" ] && cp "$HOOK" "$PG/hooks/leitura-guard"
HOOK="$PG/hooks/leitura-guard"; lr "$PG/skills/x/SKILL.md"; passa "guarda-leitura/7 arquivo do próprio plugin"; HOOK="$ROOT/hooks/leitura-guard"

# --- projeto sem Audora (/8) ---
linhas 412 "$SP/fora/g.ts"; lr "$SP/fora/g.ts"; passa "guarda-leitura/8 sem MEMORY.md"
printf '# MEMORY\nmemory-schema: 1\n' > "$SP/fora/MEMORY.md"; lr "$SP/fora/g.ts"; passa "guarda-leitura/8 MEMORY.md sem schema na 1ª linha"

# --- não texto e ausente (/9) ---
lr "$P/nao-existe.ts"; passa "guarda-leitura/9 inexistente"
lr "$P/src"; passa "guarda-leitura/9 diretório"
for e in png PDF ipynb; do linhas 412 "$P/x.$e"; lr "$P/x.$e"; passa "guarda-leitura/9 .$e"; done
perl -e 'print "a\0b\n" x 412' > "$P/bin.dat"; lr "$P/bin.dat"; passa "guarda-leitura/9 binário"

# --- pedido que a trava não entende (/10) ---
for j in 'não é json' '[]' '{}' '' '{"tool_name":"Read"}' '{"tool_name":"Read","tool_input":"x"}' '{"tool_name":"Read","tool_input":{"file_path":7}}' '{"tool_name":"Read","tool_input":{"file_path":["a"]}}' '{"tool_name":"Edit","tool_input":{"file_path":"x"}}'; do
  lg_raw "$j"; passa "guarda-leitura/10 stdin [$j]"
done

# --- formas de caminho no Windows ---
if command -v cygpath >/dev/null 2>&1; then
  lr "$(cygpath -w "$P/g.ts")"; recusa "guarda-leitura/1 caminho C:\\"
  lr "$(cygpath -m "$P/g.ts")"; recusa "guarda-leitura/1 caminho C:/"
  lr "$(cygpath -u "$(cygpath -m "$P/g.ts")")"; recusa "guarda-leitura/1 caminho POSIX"
fi
lg Read '{"file_path":"g.ts"}' "$P"; recusa "guarda-leitura/1 caminho relativo ao cwd"
report
