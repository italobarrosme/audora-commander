#!/usr/bin/env bash
# otimizacao-tokens/7 — teto de carga (bytes) do caminho MEDIUM: o texto que o
# framework põe no contexto por demanda não volta a inchar em silêncio.
# BASE = o que toda demanda MEDIUM carrega até o portão final (1 leitura de cada);
# FULL = BASE + o que só a aprovação lê (compactar, sync, filtro de decisões vivas, template do CHANGELOG).
# Medição (blobs LF): antes BASE 56237 / FULL 58036; depois BASE 53274 / FULL 58483; corte-sem-uso: BASE 51800 → 46575 / FULL 57040 → 51815; plano-mapa: BASE 46575 → 47719 / FULL 51815 → 52959; prd-foto: BASE 47719 → 47773 / FULL 52959 → 55182; parada-revisao: BASE 47773 → 47723 / FULL 55182 → 55350; leitura-por-secao: BASE 47723 → 47741 / FULL 55350 → 55368 (47678 / 55305 antes das frases de plan, execute e validate pedidas pelo A/B); skill-cleanup: BASE 47741 (igual) / FULL 55368 → 55661 (item 6 do sync).
# bloco-fechamento para o painel do VS Code (humano, 2026-10-08; motivo no nó faxina-restos): BASE 47741 → 53227 / FULL 55661 → 61147. memoria-integra/7: BASE 53227 → 53344. memoria-integra/1: BASE 53344 → 53442. memoria-integra/14: BASE 53442 → 53557. memoria-integra/15: BASE 53557 → 53752. porta-anuncio/1: BASE 53752 → 53879. porta-anuncio/4 (passo 6 pela ferramenta Skill): BASE 53879 → 53950. porta-anuncio/1 (anúncio ≤ 150 chars): BASE 53950 → 53954. porta-anuncio/1 (motivo único, ≤ 200 chars): BASE 53954 → 54029. relatorio-entrega/1 (seção Relatório de entrega no template): BASE 54029 → 56272 / FULL 62857 → 65100. relatorio-entrega/9,/11 (validate aponta o relatório): BASE 56272 → 56406 / FULL 65100 → 65234. entrega-clara/1-/14 (cartão de entrega no lugar do relatório): BASE 56406 → 57229 / FULL 65234 → 66085. entrega-clara/1 (validate fecha com o cartão; relatório velho fora): BASE 57229 → 56909 / FULL 66085 → 65765. entrega-clara/13,/10 (debug do e2e: reprovado fecha no cartão, comando no turno do cartão): BASE 56909 → 57134 / FULL 65765 → 65990. gitignore-padrao/4 (item 7 + linha da tabela): BASE 57134 → 57382 / FULL 65990 → 66238. gitignore-padrao/11 (no-template ## e2e): BASE 57382 → 57534 / FULL 66238 → 66390. gitignore-padrao/13 (regra local: no roteador): BASE 57534 → 57782 / FULL 66390 → 66638. gitignore-padrao/14 (sync move plano fora do git): FULL 66638 → 66972. gitignore-padrao/4 (debug do e2e: item 7 manda ler a reference e rodar o checar): BASE 57782 → 57885 / FULL 66972 → 67075.
# revisao-conversa-local/6: ponteiro frio e remoção de frase redundante: BASE 57800 → 57787 / FULL 67075 → 67062; tetos preservados.
# Tetos = depois + 3%, arredondado para cima em centenas. Subir teto só com motivo no nó.
# Bytes contados SEM \r: com core.autocrlf=true o checkout grava CRLF e infla a conta.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 1
S=skills; T=templates; R=skills/memory/references; V=skills/validate/references
BASE_LIST="$S/audora-commander/SKILL.md $S/memory/SKILL.md $R/registrar-no.md $T/no-template.md $S/scope/SKILL.md $S/plan/SKILL.md $T/plano-template.md $S/execute/SKILL.md $S/validate/SKILL.md $T/bloco-fechamento-template.md"
FULL_EXTRA="$R/compactar.md $V/sync.md $V/decisoes-vivas.md $T/changelog-template.md"
TETO_BASE=58000
TETO_FULL=67100
for f in $BASE_LIST $FULL_EXTRA; do assert_file "$f" "otimizacao-tokens/7 arquivo do caminho existe"; done
carga() { local t=0 f; for f in "$@"; do [ -f "$f" ] && t=$((t + $(tr -d '\r' < "$f" | wc -c))); done; echo "$t"; }
base="$(carga $BASE_LIST)"; full=$((base + $(carga $FULL_EXTRA)))
echo "carga MEDIUM (bytes): base=$base full=$full — tetos $TETO_BASE / $TETO_FULL"
[ "$base" -le "$TETO_BASE" ] && ok || ko "otimizacao-tokens/7 carga BASE $base > teto $TETO_BASE — enxugar ou justificar novo teto no nó"
[ "$full" -le "$TETO_FULL" ] && ok || ko "otimizacao-tokens/7 carga FULL $full > teto $TETO_FULL — enxugar ou justificar novo teto no nó"
report
