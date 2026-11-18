#!/usr/bin/env bash
# consulta-contexto — buscas literais limitadas sem mudar a memória v1.
source "$(dirname "$0")/lib.sh"
Q="$ROOT/hooks/memory-query"
assert_file "$Q" 'consulta-contexto/6 CLI de consulta existe'
if [ ! -f "$Q" ]; then report; exit $?; fi

p="$SP/projeto com espaço e ação"
mkdir -p "$p/docs/audora/memory" "$p/docs/audora/arquivo"
cat > "$p/MEMORY.md" <<'EOF'
memory-schema: 1

## Propósito [carga: sempre]
x
## Constituição [carga: sempre]
- stack: x
## Aprendizados [carga: sempre]
- 2026-01-01 | plan | M1 cache legado
- 2026-01-02 | execute | M2 antigo cache [invalidado-em: 2026-02-01]
## Índice de nós [carga: sempre]
- checkout | in-progress | Checkout | Fecha pedido com cache | cache, pedido | src/
- pagamento | planned | Pagamento | Cobra pedido | pagamento | src/pay
- entregue | delivered | Entregue → docs/audora/arquivo/2026-01-01-entregue.md
- descartado | discarded | Descartado → docs/audora/arquivo/2026-01-01-descartado.md
EOF
cat > "$p/docs/audora/memory/checkout.md" <<'EOF'
---
id: checkout
estado: in-progress
depende-de: [entregue, ausente]
---
ESTE_CORPO_NAO_E_CONSULTADO
EOF
printf '\377\n' >> "$p/docs/audora/memory/checkout.md"
printf 'nao e UTF-8: \377\n' > "$p/docs/audora/arquivo/2026-01-01-entregue.md"
cat > "$p/docs/audora/aprendizados.md" <<'EOF'
# Aprendizados
- 2026-01-01 | execute | E1 cache
- 2026-01-02 | plan | P1 outro
- 2026-01-03 | execute | VELHO cache [invalidado-em: 2026-02-01]
- 2026-01-04 | e2e | X1 Cache com ação e 🏁
- 2026-01-05 | execute | L1 [a-z].* literalmente
- 2026-01-06 | execute | L2 $(touch query-canary) literalmente
EOF
cat > "$p/docs/audora/decisoes-vivas.md" <<'EOF'
# Decisões vivas
- 2026-01-01 | x | D1 cache válido
- 2026-01-02 | x | D2 cache velho [invalidado-em: 2026-02-01]
EOF

query() { out="$(bash "$Q" "$@")"; code=$?; }
field() { printf '%s' "$out" | AUDORA_QUERY_FIELD="$1" perl -MJSON::PP -0777 -ne 'my $d=decode_json($_); my $v=$d->{$ENV{AUDORA_QUERY_FIELD}}; print ref $v eq "JSON::PP::Boolean" ? ($v ? 1 : 0) : defined $v ? $v : "null"'; }
texts() { printf '%s' "$out" | perl -MJSON::PP -0777 -ne 'binmode STDOUT, ":encoding(UTF-8)"; my $d=decode_json($_); print join("|",map { $_->{text} } @{$d->{results}})'; }
ids() { printf '%s' "$out" | perl -MJSON::PP -0777 -ne 'binmode STDOUT, ":encoding(UTF-8)"; my $d=decode_json($_); print join(" ",map { $_->{id} } @{$d->{results} // []})'; }

query search --root "$p" --source learnings --term cache --phase plan
assert_eq 0 "$code" 'consulta-contexto/1 consulta valida sai 0'
assert_eq 4 "$(field matched)" 'consulta-contexto/2 fase OU termos inclui fonte nova e legado'
assert_not_contains "$(texts)" 'VELHO' 'consulta-contexto/1 aprendizado invalidado excluido'
assert_not_contains "$(texts)" 'M2' 'consulta-contexto/1 legado invalidado excluido'
assert_contains "$(texts)" 'M1' 'consulta-contexto/2 busca tambem no legado'
assert_contains "$out" '"path":"docs/audora/aprendizados.md"' 'consulta-contexto/3 cita fonte'
assert_contains "$out" '"line":2' 'consulta-contexto/3 cita linha real'
query search --root "$p" --source decisions --term cache
assert_eq 1 "$(field matched)" 'consulta-contexto/1 decisoes invalidadas excluidas'
query search --root "$p" --source learnings --term '[a-z].*'
assert_eq 1 "$(field matched)" 'consulta-contexto/1 metacaracteres sao literais'
query search --root "$p" --source learnings --term '$(touch query-canary)'
assert_eq 1 "$(field matched)" 'consulta-contexto/1 shell e dado literal'
assert_no_file "$p/query-canary" 'consulta-contexto/5 nenhum shell executado'
query search --root "$p" --source learnings --term 'AÇÃO'
assert_eq 1 "$(field matched)" 'consulta-contexto/1 Unicode sem diferenciar caixa'
query search --root "$p" --source learnings --term ausente
assert_eq 0 "$code" 'consulta-contexto/3 vazio nao e erro'
assert_eq 0 "$(field returned)" 'consulta-contexto/3 vazio tem zero hits'
query search --root "$p" --source learnings
assert_eq 0 "$(field returned)" 'consulta-contexto/3 sem consulta nao despeja base'

query search --root "$p" --source learnings --term cache --limit 1
assert_eq 1 "$(field returned)" 'consulta-contexto/3 limite aplicado'
assert_eq 1 "$(field truncated)" 'consulta-contexto/3 truncamento de hits explicito'
query search --root "$p" --source learnings --term cache
assert_eq 20 "$(field limit)" 'consulta-contexto/3 limite padrao 20'
for bad in 0 201 -1 1.5 abc; do
  query search --root "$p" --source learnings --term cache --limit "$bad"
  assert_eq 2 "$code" "consulta-contexto/3 limite invalido $bad"
done
query search --root "$p" --source invalida --term cache
assert_eq 2 "$code" 'consulta-contexto/5 fonte invalida'
query search --root "$p" --term ''
assert_eq 2 "$code" 'consulta-contexto/5 termo vazio nao vira dump'
query search --root "$p" --source decisions --phase plan
assert_eq 2 "$code" 'consulta-contexto/5 fase nao se aplica a decisoes'

query index --root "$p"
assert_eq 'checkout pagamento' "$(ids)" 'consulta-contexto/4 indice ativo preserva planned'
query index --root "$p" --id checkout
assert_eq 0 "$code" 'consulta-contexto/4 dependencia ausente e explicita sem dado inventado'
assert_eq 'checkout entregue' "$(ids)" 'consulta-contexto/4 dependencia entregue resolvida um salto'
assert_contains "$out" '"missing_dependencies":["ausente"]' 'consulta-contexto/4 dependencia inexistente explicita'
assert_not_contains "$out" 'ESTE_CORPO' 'consulta-contexto/4 corpo de no nao entra'
query index --root "$p" --id desconhecido
assert_eq 0 "$(field returned)" 'consulta-contexto/4 ID desconhecido e vazio'
query index --root "$p" --id ../fora
assert_eq 2 "$code" 'consulta-contexto/4 ID com traversal recusado'
query index --root "$p" --id ''
assert_eq 2 "$code" 'consulta-contexto/4 ID vazio nao vira consulta geral'
printf -- '- retro | hotfix-pending-record | Registro retroativo | r | k | —\n- área | planned | Área Unicode | r | k | src/\n' >> "$p/MEMORY.md"
printf -- '---\nid: área\nestado: planned\ndepende-de: [retro]\n---\n' > "$p/docs/audora/memory/área.md"
query index --root "$p" --id retro
assert_eq 0 "$code" 'consulta-contexto/4 hotfix sem corpo e compativel com v1'
assert_eq retro "$(ids)" 'consulta-contexto/4 hotfix mantem identidade original'
query index --root "$p" --id área
assert_eq 0 "$code" 'consulta-contexto/4 ID Unicode seguro e literal'
assert_eq 'área retro' "$(ids)" 'consulta-contexto/4 ID Unicode e dep preservados'
mkdir "$SP/invalid-index"
printf 'memory-schema: 1\n# sem indice\n' > "$SP/invalid-index/MEMORY.md"
query index --root "$SP/invalid-index"
assert_eq 2 "$code" 'consulta-contexto/4 secao de indice ausente e erro'
printf 'memory-schema: 1\n## Índice de nós [carga: sempre]\n' > "$SP/invalid-index/MEMORY.md"
query index --root "$SP/invalid-index"
assert_eq 0 "$code" 'consulta-contexto/4 indice presente vazio e valido'
assert_eq 0 "$(field returned)" 'consulta-contexto/4 indice vazio sem no inventado'
mkdir "$SP/not-a-tree"
printf 'nao e diretorio\n' > "$SP/not-a-tree/docs"
query search --root "$SP/not-a-tree" --source decisions --term qualquer
assert_eq 3 "$code" 'consulta-contexto/5 ancestral regular nao e fonte opcional ausente'

# Comparação determinística do mesmo índice v1: completo versus recorte ativo.
mkdir "$SP/indice-grande"
printf 'memory-schema: 1\n## Índice de nós [carga: sempre]\n- ativo | planned | Ativo | r | k | src/\n' > "$SP/indice-grande/MEMORY.md"
for n in $(seq 1 100); do printf -- '- frio-%s | delivered | Frio → docs/audora/arquivo/2026-01-01-frio-%s.md\n' "$n" "$n"; done >> "$SP/indice-grande/MEMORY.md"
query index --root "$SP/indice-grande"
assert_eq ativo "$(ids)" 'consulta-contexto/4 historico nao entra no recorte ativo'
old_bytes="$(wc -c < "$SP/indice-grande/MEMORY.md")"
new_bytes="$(printf '%s\n' "$out" | wc -c)"
[ "$new_bytes" -lt "$old_bytes" ] && ok || ko 'consulta-contexto/6 recorte da fixture nao reduz bytes de contexto'
printf 'consulta-contexto fixture A/B bytes: indice=%s resposta=%s\n' "$old_bytes" "$new_bytes"

# Refinar metadados encontra ID desconhecido além da primeira página de hits.
mkdir -p "$SP/ativos/docs/audora/memory"
printf 'memory-schema: 1\n## Índice de nós [carga: sempre]\n' > "$SP/ativos/MEMORY.md"
for n in $(seq 1 100); do printf -- '- item-%s | planned | Item %s | resumo | k | src/\n' "$n" "$n"; done >> "$SP/ativos/MEMORY.md"
printf -- '- alvo | planned | Depois dos cem [a-z].* | alvo raro | k | src/\n' >> "$SP/ativos/MEMORY.md"
printf '\377' > "$SP/ativos/docs/audora/memory/alvo.md"
query index --root "$SP/ativos" --limit 20
assert_eq 20 "$(field returned)" 'consulta-contexto/4 indice grande continua limitado'
assert_eq 1 "$(field truncated)" 'consulta-contexto/4 indice grande informa hits omitidos'
query index --root "$SP/ativos" --term ausente --term ALVO
assert_eq 0 "$code" 'consulta-contexto/4 termos refinam indice sem ler corpos'
assert_eq alvo "$(ids)" 'consulta-contexto/4 OU literal encontra ID apos os primeiros20'
query index --root "$SP/ativos" --term '[a-z].*'
assert_eq alvo "$(ids)" 'consulta-contexto/4 metacaracteres no indice sao literais'
query index --root "$SP/ativos" --id alvo --term raro
assert_eq 2 "$code" 'consulta-contexto/4 termos e ID sao exclusivos para nao filtrar dependencias'

# Uma linha enorme tambem precisa de limite, sem esconder truncamento.
perl -e 'print "- 2026-01-07 | execute | HUGE ", "x" x 10000, "\n"' >> "$p/docs/audora/aprendizados.md"
query search --root "$p" --source learnings --term HUGE
assert_eq 1 "$(field truncated)" 'consulta-contexto/3 texto encurtado torna truncamento explicito'
assert_contains "$out" '"text_truncated":true' 'consulta-contexto/3 truncamento por hit explicito'
for n in $(seq 1 200); do printf -- '- 2026-01-08 | execute | MANY %s %02048d\n' "$n" 0; done >> "$p/docs/audora/aprendizados.md"
query search --root "$p" --source learnings --term MANY --limit 200
assert_eq 1 "$(field truncated)" 'consulta-contexto/3 teto JSON explicito'
[ "${#out}" -le 65536 ] && ok || ko 'consulta-contexto/3 resposta JSON excedeu 64KiB'

# Metadados também compartilham o orçamento; IDs ausentes não são textos cortáveis.
mkdir -p "$SP/deps-grandes/docs/audora/memory"
printf 'memory-schema: 1\n## Índice de nós [carga: sempre]\n- x | in-progress | X | r | k | src/\n' > "$SP/deps-grandes/MEMORY.md"
perl -e 'binmode STDOUT, ":encoding(UTF-8)"; my @d=map { ("\x{4E2D}" x 107) . "Z" . sprintf("%03d",$_) } 1..200; print "---\ndepende-de: [",join(",",@d),"]\n---\n"' > "$SP/deps-grandes/docs/audora/memory/x.md"
[ "$(wc -c < "$SP/deps-grandes/docs/audora/memory/x.md")" -lt 65536 ] && ok || ko 'consulta-contexto/3 fixture de frontmatter excedeu limite de entrada'
query index --root "$SP/deps-grandes" --id x
assert_eq 0 "$code" 'consulta-contexto/3 metadados grandes produzem resposta valida truncada'
assert_eq x "$(ids)" 'consulta-contexto/3 hit do no solicitado tem prioridade'
assert_eq 200 "$(field missing_dependencies_count)" 'consulta-contexto/3 total de dependencias ausentes preservado'
assert_eq 1 "$(field missing_dependencies_truncated)" 'consulta-contexto/3 corte da lista de dependencias e explicito'
assert_eq 1 "$(field truncated)" 'consulta-contexto/3 metadados omitidos marcam truncamento global'
[ "$(printf '%s\n' "$out" | wc -c)" -le 65536 ] && ok || ko 'consulta-contexto/3 JSON Unicode excedeu 64KiB'
intact="$(printf '%s' "$out" | perl -MJSON::PP -0777 -ne 'my $d=decode_json($_); my $m=$d->{missing_dependencies}//[]; my $ok=@$m && @$m<200 && !(grep { length($_)!=111 } @$m); print $ok ? 1 : 0')"
assert_eq 1 "$intact" 'consulta-contexto/3 dependencias sao omitidas inteiras, IDs nao sao cortados'
perl -e 'print "---\ndepende-de: [",join(",",map { "dep-$_" } 1..201),"]\n---\n"' > "$SP/deps-grandes/docs/audora/memory/x.md"
query index --root "$SP/deps-grandes" --id x
assert_eq 0 "$code" 'consulta-contexto/4 limite de hits nao limita numero de dependencias da fonte'
assert_eq 201 "$(field missing_dependencies_count)" 'consulta-contexto/4 todas as dependencias curtas sao contabilizadas'

before="$(find "$p" -type f -exec sha256sum {} \; | LC_ALL=C sort)"
query search --root "$p" --source decisions --term cache
after="$(find "$p" -type f -exec sha256sum {} \; | LC_ALL=C sort)"
assert_eq "$before" "$after" 'consulta-contexto/5 consultas nao alteram arquivos'
assert_contains "$out" '"bytes_read":' 'consulta-contexto/6 telemetria de bytes presente'
assert_not_contains "$out" 'tokens' 'consulta-contexto/6 nao inventa medicao de tokens'

# Arquivo opcional ausente e valido; arquivo ilegivel/fora da raiz nao e.
rm "$p/docs/audora/decisoes-vivas.md"
query search --root "$p" --source decisions --term cache
assert_eq 0 "$code" 'consulta-contexto/3 fonte opcional ausente nao e erro'
assert_eq 0 "$(field returned)" 'consulta-contexto/3 fonte ausente e vazia'
printf '\377' > "$p/docs/audora/decisoes-vivas.md"
query search --root "$p" --source decisions --term cache
assert_eq 3 "$code" 'consulta-contexto/5 UTF-8 invalido e erro'
rm "$p/docs/audora/decisoes-vivas.md"
printf 'SEGREDO_FORA\n' > "$SP/externo.md"
if perl -e 'symlink($ARGV[0],$ARGV[1]) or exit 1' "$SP/externo.md" "$p/docs/audora/decisoes-vivas.md" 2>/dev/null && [ -L "$p/docs/audora/decisoes-vivas.md" ]; then
  query search --root "$p" --source decisions --term SEGREDO
  assert_eq 3 "$code" 'consulta-contexto/5 symlink externo recusado'
  assert_not_contains "$out" 'SEGREDO_FORA' 'consulta-contexto/5 canario nao retornado'
  rm "$p/docs/audora/decisoes-vivas.md"
else
  echo 'SKIP: symlink indisponivel nesta plataforma'
  rm -f "$p/docs/audora/decisoes-vivas.md"
fi

case "$(uname -s)" in
  MINGW*|MSYS*)
    mkdir -p "$SP/jroot" "$SP/jtarget/audora"
    printf -- '- 2026-01-01 | x | SEGREDO_FORA\n' > "$SP/jtarget/audora/decisoes-vivas.md"
    export AUDORA_QUERY_LINK="$(cygpath -w "$SP/jroot/docs")" AUDORA_QUERY_TARGET="$(cygpath -w "$SP/jtarget")"
    if powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_QUERY_LINK -Target $env:AUDORA_QUERY_TARGET -ErrorAction Stop | Out-Null' 2>/dev/null; then
      query search --root "$SP/jroot" --source decisions --term SEGREDO
      assert_eq 3 "$code" 'consulta-contexto/5 junction externo recusado antes da leitura'
      assert_not_contains "$out" 'SEGREDO_FORA' 'consulta-contexto/5 junction nao expõe canario'
      powershell.exe -NoProfile -NonInteractive -Command '[System.IO.Directory]::Delete($env:AUDORA_QUERY_LINK)' >/dev/null
    else echo 'SKIP: junction indisponivel nesta plataforma'; fi
    unset AUDORA_QUERY_LINK AUDORA_QUERY_TARGET ;;
esac

out="$(PATH="$SP/sem-runtime" "$BASH" "$Q" search --root "$p" --term cache)"; code=$?
assert_eq 3 "$code" 'consulta-contexto/5 runtime ausente e erro explicito'
assert_contains "$out" 'runtime_unavailable' 'consulta-contexto/5 runtime ausente nao parece busca vazia'

report
