---
id: guarda-leitura
estado: delivered
origem: humano
depende-de: []
arquivos: [.codex-plugin/plugin.json, .gitignore, CHANGELOG.md, MEMORY.md, PRD.md, README.md, README.pt-BR.md, codex-skills/audora-commander/SKILL.md, docs/audora/aprendizados.md, docs/audora/decisoes-vivas.md, hooks/doctor, hooks/hooks.json, hooks/leitura-guard, templates/harness-capabilities.json, tests/codex-hook-probe.sh, tests/test-guarda-leitura.sh, tests/test-release-017.sh]
keywords: [leitura, hook, tokens, contexto, trecho, shell, codex]
resumo: Trava mecânica para a regra de ler arquivo grande por trecho; leitura com faixa explícita passa.
atualizado-em: 2026-12-30
---

# guarda-leitura

## objetivo

Fazer valer de forma mecânica a regra "arquivo com mais de 200 linhas é lido
pelo trecho", hoje só em prosa, para a sessão carregar menos contexto inútil.

## criterios-aceite

Termos: "arquivo grande" = arquivo de texto com mais de 200 linhas. "Leitura
inteira" = pedir o arquivo sem dizer a faixa, pela ferramenta de leitura ou por
comando de shell que só despeja o conteúdo (`cat`, `nl`, `less`, `more`,
`Get-Content`, `gc`, `type`).

- **guarda-leitura/1** — QUANDO o modelo pedir leitura inteira de arquivo grande num projeto com Audora O SISTEMA DEVE recusar antes de o conteúdo entrar no contexto, no Claude Code e no Codex
- **guarda-leitura/2** — QUANDO recusar O SISTEMA DEVE dizer ao modelo o nome do arquivo, o total de linhas e a saída: ler o trecho do mapa do plano ou buscar o símbolo e pedir a faixa
- **guarda-leitura/3** — QUANDO o pedido trouxer faixa explícita (`offset` ou `limit`, `sed -n`, `head`, `tail`, `-TotalCount`, `-Tail`) O SISTEMA DEVE deixar passar, qualquer que seja o tamanho da faixa
- **guarda-leitura/4** — QUANDO o arquivo tiver 200 linhas ou menos O SISTEMA DEVE deixar passar
- **guarda-leitura/5** — QUANDO o comando de shell mandar o conteúdo para um filtro ou para outro arquivo (`cat x | grep y`, `cat x > y`) O SISTEMA DEVE deixar passar
- **guarda-leitura/6** — QUANDO um comando composto ou com vários arquivos incluir ao menos uma leitura inteira de arquivo grande O SISTEMA DEVE recusar o comando e nomear cada arquivo grande
- **guarda-leitura/7** — QUANDO o arquivo estiver em `docs/audora/` do projeto ou dentro do próprio plugin O SISTEMA DEVE deixar passar
- **guarda-leitura/8** — QUANDO o projeto não tiver `MEMORY.md` com `memory-schema` O SISTEMA DEVE deixar passar toda leitura
- **guarda-leitura/9** — QUANDO o arquivo não existir, for imagem, PDF, notebook ou binário O SISTEMA DEVE deixar passar, e a ferramenta responde como hoje
- **guarda-leitura/10** — QUANDO a trava falhar ou não entender o pedido O SISTEMA DEVE deixar passar, sem travar a sessão
- **guarda-leitura/11** — QUANDO um subagente fizer leitura inteira de arquivo grande O SISTEMA DEVE aplicar a mesma regra da sessão principal
- **guarda-leitura/12** — QUANDO o plugin for instalado no Codex O SISTEMA DEVE avisar que a trava só age depois de o usuário confiar no hook em `/hooks`, e nunca anunciar a trava como ativa antes disso
- **guarda-leitura/13** — QUANDO a demanda chegar ao portão final O SISTEMA DEVE mostrar a mesma tarefa rodada sem e com a trava: caracteres lidos, custo, resultado da tarefa e quantas vezes o arquivo inteiro foi lido em fatias

## fora-de-escopo

Modelo barato para resumir leitura ou escrever código; reduzir saída de suíte e de `git diff`; impedir que o modelo leia o arquivo inteiro em fatias (só medir); limite configurável; leitura feita por script (`python`, `node`, `awk`); outros hooks do Audora no Codex.

## decisoes

- 2026-12-30 (humano): leitura inteira de arquivo grande é sempre bloqueada, e leitura com faixa explícita passa, mesmo que a faixa seja grande. Descartadas: bloquear sem saída (trava quando o arquivo inteiro é necessário) e liberar na segunda tentativa (o modelo aprende a insistir).
- 2026-12-30 (humano): Claude e Codex na mesma demanda. Descartado: Claude primeiro (deixaria o Codex sem a melhoria pedida para os dois).
- 2026-12-30 (humano): age só em projeto com Audora. Descartado: todo projeto (mudaria repositórios que não usam o framework).
- 2026-12-30 (humano): `docs/audora/` e arquivos do plugin passam inteiros. Descartados: todo Markdown (README longo seguiria entrando) e nenhuma exceção (planos reais têm de 302 a 852 linhas e a execute os lê inteiros).
- 2026-12-30 (IA): limite 200, o número que execute e debug já usam.
- 2026-12-30 (humano): portão de escopo APROVADO ("aprovo o escopo"), 13 critérios.
- 2026-12-30 (humano): portão final APROVADO ("aprovo e pode mergear"), com merge local na `main` e decisão viva sem corte. e2e 13 de 13; gate exit 0 em 60c9fe1.
- 2026-12-30 (humano): ressalva aceita — a trava é guia, não muro: fatias, `cat < arquivo`, `cat *.ts` e script passam.
- 2026-12-30 (humano): ressalva aceita — no Codex só o bloqueio foi provado; economia não medida.
- 2026-12-30 (humano): ressalva aceita — testes do Dreaming com prazo curto falham de forma intermitente sob carga e derrubam o gate.
- 2026-12-30 (humano): ressalva aceita — a trava só chega aos plugins instalados com a release 0.18.0.

## medicao

2026-12-30 (/13), Claude Code 2.1.332, `sonnet`, 3 runs por braço, US$ 1,34 no total (com o run do subagente). Tarefa: achar e consertar 1 defeito em projeto Node com 3 módulos de 628 a 760 linhas.

| run | chars lidos | US$ | teste | inteiros | em fatias | recusas | chamadas | s |
|---|---|---|---|---|---|---|---|---|
| sem 1 / 2 / 3 | 14967 / 16078 / 15355 | 0,244 / 0,155 / 0,171 | 3 de 3 | 3 / 3 / 3 | 0 / 0 / 0 | 0 / 0 / 0 | 5 / 5 / 7 | 15 / 15 / 17 |
| com 1 / 2 / 3 | 8418 / 7879 / 13528 | 0,242 / 0,148 / 0,170 | 3 de 3 | 0 / 0 / 0 | 0 / 0 / 0 | 1 / 1 / 1 | 7 / 7 / 7 | 21 / 18 / 22 |
| média sem → com | 15467 → 9942 (-36%) | 0,190 → 0,187 (-2%) | igual | 3 → 0 | 0 | 0 → 1 | 5,7 → 7,0 | 15,7 → 20,3 (+29%) |

- Lê menos e resolve igual; o custo não mudou de forma perceptível e o tempo subiu. n=3 e uma tarefa só: indício, não prova.
- Ninguém contornou a trava em fatias.
- Limite da fixture: os 3 `cat` vinham no mesmo comando do teste que falha, e o Claude Code corta a saída de comando com erro (~10 mil chars de 68 mil). Sem o corte, o braço sem trava leria mais.
- /11: `cat` de 760 linhas dentro de subagente foi recusado com a mensagem da trava.
- Codex: só o bloqueio foi provado (`tests/codex-hook-probe.sh`, 4 de 4, `codex-cli 0.166.0-alpha.6`); economia não medida.

## delta

## e2e

- guarda-leitura/1 · passou · Read, `cat` e Codex real recusados sem conteúdo no retorno
- guarda-leitura/2 · passou · recusa traz arquivo, 412 linhas e a saída
- guarda-leitura/3 · passou · Read com offset/limit e `sed -n` devolveram conteúdo
- guarda-leitura/4 · passou · arquivo de 50 linhas lido; 200/201 no teste
- guarda-leitura/5 · passou · `cat | wc -l` devolveu a contagem
- guarda-leitura/6 · passou · `cat pequeno grande` recusado, só o grande nomeado
- guarda-leitura/7 · passou · plano de 412 linhas lido por Read e `cat`
- guarda-leitura/8 · passou · projeto sem `MEMORY.md` lê inteiro
- guarda-leitura/9 · passou · inexistente dá erro normal; PNG lido
- guarda-leitura/10 · passou · `cat src/gr*.js` passou e a sessão seguiu
- guarda-leitura/11 · passou · `cat` de 760 linhas recusado dentro de subagente
- guarda-leitura/12 · passou · sem confiança o hook não roda; textos avisam
- guarda-leitura/13 · passou · 6 runs, tabela em `## medicao`
relatório: local: docs/audora/e2e/e2e-guarda-leitura.md

## feedback-reprovacao
