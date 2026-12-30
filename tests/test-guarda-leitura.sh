#!/usr/bin/env bash
# guarda-leitura — leitura inteira de arquivo com mais de 200 linhas é recusada.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 1
HOOK="$ROOT/hooks/leitura-guard"

# js <texto> — string JSON (sem perl: são centenas de casos)
js() { local s="${1//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\n'/\\n}"; printf '"%s"' "$s"; }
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

# === shell (/1, /3, /5, /6, /10) ===
linhas 300 "$P/h.ts"; linhas 10 "$P/p.ts"; linhas 412 "$P/src/big.ts"
lb() { lg "${2:-Bash}" "{\"command\":$(js "$1")}" "$P"; }
for c in 'cat g.ts' 'nl -ba g.ts' 'less g.ts' 'more g.ts' 'cat "g.ts"' "cat 'g.ts'" 'cat g.ts 2>/dev/null' 'cat g.ts 2>&1' 'cat ./g.ts' \
         'cat -- g.ts' '/usr/bin/cat g.ts' 'cd src && cat big.ts' 'cd src; cat ../g.ts' 'git status; cat g.ts' 'cat p.ts || cat g.ts' $'ls\ncat g.ts' "cat ${P// /\\ }/g.ts"; do
  lb "$c"; recusa "guarda-leitura/1 [$c]"
done
for c in 'Get-Content g.ts' 'gc g.ts' 'get-content -Raw g.ts' 'Get-Content -Path g.ts -Encoding UTF8' 'Get-Content -LiteralPath "g.ts"' 'type g.ts' 'Get-Content .\src\big.ts' 'Set-Location src; gc big.ts' 'Get-Content g.ts 2>$null' 'gc p.ts,g.ts'; do
  lb "$c" PowerShell; recusa "guarda-leitura/1 PowerShell [$c]"
done
lb 'Get-Content g.ts'; recusa "guarda-leitura/1 Codex manda PowerShell como Bash"
if command -v cygpath >/dev/null 2>&1; then
  lb "cat \"$(cygpath -m "$P/g.ts")\""; recusa "guarda-leitura/1 shell C:/"
  lb "Get-Content '$(cygpath -w "$P/g.ts")'"; recusa "guarda-leitura/1 shell C:\\"
fi

# faixa explícita (/3)
for c in "sed -n '1,400p' g.ts" 'head -n 400 g.ts' 'tail -300 g.ts' 'Get-Content g.ts -TotalCount 400' 'gc g.ts -Tail 300' 'gc -Head 5 g.ts' 'gc g.ts -First 5'; do
  lb "$c"; passa "guarda-leitura/3 [$c]"
done

# filtro ou arquivo (/5)
for c in 'cat g.ts | grep x' 'cat g.ts > y' 'cat g.ts >> y' 'cat g.ts 2>/dev/null | wc -l' 'Get-Content g.ts | Select-Object -First 5' 'cat g.ts &> y'; do
  lb "$c"; passa "guarda-leitura/5 [$c]"
done

# composto e vários arquivos (/6)
lb 'cat p.ts g.ts h.ts g.ts'
assert_eq "leitura-guard: leitura inteira recusada — g.ts (412 linhas; limite 200); h.ts (300 linhas; limite 200). $DICA" "$(razao)" "guarda-leitura/6 nomeia cada arquivo grande uma vez"
lb 'cat g.ts | wc -l; cat h.ts'; recusa "guarda-leitura/6 parte com filtro não livra a outra"
assert_not_contains "$(razao)" 'g.ts' "guarda-leitura/6 só o arquivo que entraria inteiro"
lb 'cat p.ts && ls'; passa "guarda-leitura/6 composto só com arquivo pequeno"
lb "cat g.ts; touch canario"; recusa "guarda-leitura/10 composto com efeito"; assert_no_file "$P/canario" "guarda-leitura/10 a trava não executa o comando"

# não entendido (/10)
for c in 'echo "cat g.ts"' 'grep cat g.ts' 'git show HEAD:g.ts' 'cat $F' 'cat "$F"' 'cat *.ts' 'cat `ls`' 'cat $(ls g.ts)' 'cd "$X" && cat big.ts' 'cd - ; cat g.ts' 'cat "g.ts' $'cat <<\'EOF\'\ncat g.ts\nEOF' 'cat' '' '# cat g.ts' 'echo a # ; cat g.ts'; do
  lb "$c"; passa "guarda-leitura/10 [$c]"
done
lg Bash '{}' "$P"; passa "guarda-leitura/10 sem command"
lg Bash '{"command":["cat","g.ts"]}' "$P"; passa "guarda-leitura/10 command em lista"
perl -e 'print q({"tool_name":"Bash","cwd":"/","tool_input":{"command":"echo ), "a " x 100000, q("}})' > "$SP/longo"
SECONDS=0; out="$(bash "$HOOK" < "$SP/longo" 2>"$SP/err")"; code=$?; err="$(cat "$SP/err")"; passa "guarda-leitura/10 comando de 200 KB"
[ "$SECONDS" -lt 10 ] && ok || ko "guarda-leitura/10 comando de 200 KB em ${SECONDS}s (teto 10)"

# === registro no Claude Code (/1, /11) ===
# campo <arquivo> <chave>... — valor JSON (objeto/lista em forma canônica)
campo() {
  local f="$1"; shift
  perl -MJSON::PP -0777 -e 'my $j = JSON::PP->new->canonical; my $f = shift; open my $h, "<", $f; my $d = eval { $j->decode(<$h>) };
    for (@ARGV) { $d = ref $d eq "ARRAY" ? $d->[$_] : ref $d eq "HASH" ? $d->{$_} : undef } print ref $d ? $j->encode($d) : $d // ""' "$f" "$@"
}
HJ=hooks/hooks.json
assert_eq Write "$(campo $HJ hooks PreToolUse 0 matcher)" "guarda-leitura/11 anuncio-guard segue no índice 0"
assert_eq 'Read|Bash|PowerShell' "$(campo $HJ hooks PreToolUse 1 matcher)" "guarda-leitura/11 matcher no Claude"
assert_eq '[{"async":false,"command":"\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.cmd\" leitura-guard","shell":"bash","type":"command"}]' \
  "$(campo $HJ hooks PreToolUse 1 hooks)" "guarda-leitura/11 comando no Claude"
lb 'cat g.ts'; direto="$out"
pl="{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"cat g.ts\"},\"cwd\":$(js "$P"),\"agent_id\":\"a1\",\"agent_type\":\"Explore\"}"
lg_raw "$pl"; assert_eq "$direto" "$out" "guarda-leitura/11 subagente recebe a mesma recusa"
out="$(printf '%s' "$pl" | bash hooks/run-hook.cmd leitura-guard 2>&1)"; code=$?
assert_eq 0 "$code" "guarda-leitura/11 wrapper → exit 0"; assert_eq "$direto" "$out" "guarda-leitura/11 wrapper repassa a recusa"
SECONDS=0; printf '{"tool_name":"Bash","tool_input":{"command":"ls"},"cwd":"/"}' | bash hooks/run-hook.cmd leitura-guard
[ "$SECONDS" -lt 10 ] && ok || ko "guarda-leitura/10 comando sem leitura em ${SECONDS}s (teto 10)"
PKG="$SP/pacote"; mkdir -p "$PKG"; cp -R .claude-plugin agents hooks skills templates install.cmd install.sh "$PKG/"; rm "$PKG/hooks/leitura-guard" 2>/dev/null
assert_contains "$(bash hooks/doctor manifest --root "$PKG" 2>&1)" '"path":"hooks/leitura-guard"' "guarda-leitura/11 doctor cobra o hook ausente"
CAP=templates/harness-capabilities.json
assert_eq '{"artifacts":["hooks/hooks.json","hooks/leitura-guard"],"declared":true,"id":"read_guard","required":true,"semantics":"pre-read-deny"}' \
  "$(campo $CAP harnesses claude capabilities 4)" "guarda-leitura/11 capacidade no Claude"

# === registro no Codex (/1, /12); a prova no binário real é tests/codex-hook-probe.sh ===
CX=.codex-plugin/plugin.json
assert_eq '[{"hooks":[{"command":"\"${PLUGIN_ROOT}/hooks/run-hook.cmd\" leitura-guard","commandWindows":"& \"${PLUGIN_ROOT}/hooks/run-hook.cmd\" leitura-guard","type":"command"}],"matcher":"^Bash$"}]' \
  "$(campo $CX hooks hooks PreToolUse)" "guarda-leitura/12 comando no Codex"
assert_eq "{\"PreToolUse\":$(campo $CX hooks hooks PreToolUse)}" "$(campo $CX hooks hooks)" "guarda-leitura/12 nenhum outro hook no Codex"
flat() { tr -d '\r' < "$1" | tr '\n' ' ' | tr -s ' '; }
sk="$(flat codex-skills/audora-commander/SKILL.md)"
assert_contains "$sk" 'A trava de leitura só age depois que o usuário confiar no hook em /hooks; sem essa confirmação, não a anuncie como ativa.' "guarda-leitura/12 entrada Codex não finge trava ativa"
assert_contains "$sk" 'SessionStart e os guards de memória não estão integrados' "guarda-leitura/12 demais hooks seguem fora"
assert_eq '{"artifacts":["hooks/leitura-guard"],"declared":false,"id":"read_guard","required":false,"semantics":"requires-user-hook-trust"}' \
  "$(campo $CAP harnesses codex capabilities 4)" "guarda-leitura/12 capacidade Codex não declarada"
bash tests/codex-hook-probe.sh >/dev/null 2>&1; assert_eq 3 "$?" "guarda-leitura/12 sonda sem --codex-bin → 3"

# === READMEs (/12) ===
en="$(flat README.md)"; pt="$(flat README.pt-BR.md)"
assert_contains "$en" '`leitura-guard` hook (PreToolUse)' "guarda-leitura/12 README EN cita o hook"
assert_contains "$en" 'only runs after you trust it in /hooks' "guarda-leitura/12 README EN avisa da confiança"
assert_contains "$en" 'over 200 lines; an explicit range always passes, and so do `docs/audora/` and the plugin' "guarda-leitura/12 README EN diz o que passa"
assert_contains "$pt" 'hook `leitura-guard` (PreToolUse)' "guarda-leitura/12 README PT cita o hook"
assert_contains "$pt" 'só roda depois que você confiar nele em /hooks' "guarda-leitura/12 README PT avisa da confiança"
assert_contains "$pt" 'mais de 200 linhas; faixa explícita sempre passa, e também `docs/audora/` e os arquivos do plugin' "guarda-leitura/12 README PT diz o que passa"
report
