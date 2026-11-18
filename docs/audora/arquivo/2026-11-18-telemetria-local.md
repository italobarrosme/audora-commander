---
id: telemetria-local
estado: delivered
origem: humano
depende-de: [distribuicao-verificavel]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, .gitignore, hooks/trace-normalize, templates/trace-event-schema.json, templates/trace-manifest-schema.json, templates/trace-policy.json, tests/test-trace-normalize.sh, tests/test-memory-operations.sh, README.md, README.pt-BR.md]
keywords: [telemetria, traces, replay, privacidade, corpus, dreaming]
resumo: Normalizar logs selecionados em corpus local de metadados sanitizados por projeto.
atualizado-em: 2026-11-18
---

# telemetria-local

## objetivo

Entregar E6: ingestão explícita de arquivos JSONL selecionados de Claude ou
Codex para corpus local determinístico, com proveniência e cobertura.
Categoria HIGH por introduzir dados persistidos; execução autorizada pelo humano.

## criterios-aceite

- **telemetria-local/1** — QUANDO fontes forem selecionadas O SISTEMA DEVE validar projeto e caminhos, exigir autorização adicional para fonte externa e nunca varrer home ou SQLite.
- **telemetria-local/2** — QUANDO logs Claude ou Codex forem normalizados O SISTEMA DEVE exportar apenas metadados permitidos, hashes e enums sem texto de mensagens, argumentos, resultados ou caminhos brutos.
- **telemetria-local/3** — QUANDO uma chamada aparecer novamente O SISTEMA DEVE manter seu ID e contagem, completar resultado sem confundir com nova chamada e sinalizar payload conflitante como anomalia.
- **telemetria-local/4** — QUANDO houver uso de tokens O SISTEMA DEVE separar escopos cumulativo, intervalo e mensagem sem somá-los, preservando campos ausentes como unknown.
- **telemetria-local/5** — QUANDO faltarem metadados ou relações de sessão O SISTEMA DEVE declarar lacunas e agrupar recorrência apenas por sessão raiz explicitamente informada.
- **telemetria-local/6** — QUANDO uma fonte contiver tail JSON parcial O SISTEMA DEVE adiá-la; linha fechada inválida, UTF-8 inválido ou limite excedido deve impedir substituição do corpus existente.
- **telemetria-local/7** — QUANDO a ingestão terminar O SISTEMA DEVE reconstruir atomicamente o corpus somente das fontes selecionadas, registrar hash, linha, adaptador e cobertura e preservar logs originais.

## fora-de-escopo

Ingestão automática, logs reais nesta entrega, SQLite interno, recortes de
conteúdo, chamadas pagas, streaming/append incremental, atribuição autenticada,
publicação de memória e agendamento. Corpus não é memória canônica.

## decisoes

- 2026-11-17 (humano): autorizou continuar implementando E3/E6 após resultado E1/E2.
- 2026-11-17 (IA): rebuild explícito; metadados allowlist sem snippets nesta versão.
- 2026-11-17 (IA): IDs arbitrários viram SHA256 e nomes de ferramentas viram enum; relações de sessão são declaradas pelo trace, não autenticadas.
- 2026-11-17 (IA): sem somatório de tokens entre escopos; root ausente permanece unknown.
- 2026-11-17 (IA): normalizador e schemas prontos; focused60/0 Windows,58/0 POSIX. Revisão independente encontrou root ambígua e turn_context conflitante; regressões e correções incluídas. Gate conjunto/portão final sob root.
- 2026-11-17 (IA): revisão final classe b de /5 encontrou usage isolado sem gaps de sessão/root; RED63/2, corrigido com deduplicação das lacunas code/source/line. GREEN65/0 Windows e63/0 POSIX; novo gate sob root.

- 2026-11-17 (IA): gate final 2768/0 em36 arquivos, exit0 (177s); revisão1 + reverificação sem bloqueantes. Resultado humano pendente; ledger/ingestão não ativados.

- 2026-11-17 (humano): aprovou E3/E6 e autorizou E4/E7: "pode seguir". Sync/arquivamento pós-commit pendentes; Git não autorizado.

## delta

## e2e

- telemetria-local/1 · passou · fontes explícitas, projeto top/payload, opt-in externo e junction/symlink recusados; paths Windows reais.
- telemetria-local/2 · passou · canários em sessão, ferramenta, argumentos, resultados e texto ausentes; exportação restrita a hashes/enums.
- telemetria-local/3 · passou · replay1 chamada, ID estável, resultado completa chamada; conflitos payload/resultado viram anomalias.
- telemetria-local/4 · passou · uso separado message/interval/cumulative, ausentes unknown, strings numéricas rejeitadas.
- telemetria-local/5 · passou · metadata ausente explícita; root contraditória vira unknown e sai da contagem de raízes conhecidas.
- telemetria-local/6 · passou · partial tail adiada, JSON/UTF8/limite inválidos preservam corpus anterior.
- telemetria-local/7 · passou · rebuild determinístico, fonte/hash/linha/adaptador, fonte intacta; gate conjunto final2768/0.

relatório: local: docs/audora/e2e/e2e-telemetria-local.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
