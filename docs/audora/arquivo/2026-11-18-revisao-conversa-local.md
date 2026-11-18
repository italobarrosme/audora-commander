---
id: revisao-conversa-local
estado: delivered
origem: humano
depende-de: [piloto-codex-real]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/session-review, hooks/doctor, templates/session-review-preview-schema.json, templates/session-review-selection-schema.json, skills/memory/SKILL.md, skills/memory/references/session-review.md, skills/memory/references/dreaming.md, tests/test-session-review-edges.sh, tests/test-session-review.sh, tests/test-memory-operations.sh, tests/test-carga.sh, README.md, README.pt-BR.md]
keywords: [revisao, conversa, trechos, previa, evidencia]
resumo: Preparar evidência textual local de uma conversa para revisão humana sem inferência ou publicação.
atualizado-em: 2026-11-18
---

# revisao-conversa-local

## objetivo

Permitir aproveitar a conversa selecionada por meio de uma prévia local de
trechos explicitamente escolhidos, ligados às fontes para revisão humana.
Categoria HIGH por introduzir contrato de seleção de conteúdo textual.
Escopo e implementação local aprovados; nenhum executor de modelo autorizado.

## criterios-aceite

- **revisao-conversa-local/1** — QUANDO preparar a revisão O SISTEMA DEVE exigir snapshot, manifesto e seleção explícitos da conversa, conferindo projeto, identidade disponível e hashes antes de extrair texto.
- **revisao-conversa-local/2** — QUANDO selecionar trechos O SISTEMA DEVE extrair somente os campos e intervalos escolhidos de mensagens ou resultados de ferramentas, excluir instruções system/developer e recusar seleção inválida ou divergência da fonte sem publicar saída parcial.
- **revisao-conversa-local/3** — QUANDO gerar a prévia O SISTEMA DEVE limitar a oito trechos, quatro mil bytes por trecho e trinta e dois mil bytes totais, preservando referências às linhas e aos hashes sem prometer sanitização automática de dados sensíveis.
- **revisao-conversa-local/4** — QUANDO apresentar evidências de uma conversa O SISTEMA DEVE marcar revisão humana obrigatória, generalização não demonstrada e publicação indisponível, sem produzir candidato E7 ou afirmar recorrência entre sessões.
- **revisao-conversa-local/5** — QUANDO executar o preparo O SISTEMA DEVE operar somente localmente, sem rede, modelo, interpretação de comandos dos trechos, escrita na memória canônica ou ativação de store e políticas.
- **revisao-conversa-local/6** — QUANDO distribuir a ferramenta O SISTEMA DEVE disponibilizá-la sob demanda, preservar contratos E6/E7/Codex existentes e demonstrar os limites e recusas com testes locais.

## fora-de-escopo

Inferência Codex ou outro modelo; coleta de outras conversas; exportação de
instruções system/developer; remoção automática garantida de segredos; publicação
ou aplicação de propostas; relaxamento de duas raízes no E7; ativação E9;
alteração de autenticação; Git mutante. Prévia não equivale a aprendizado validado.

## decisoes

- 2026-11-18 (IA, proposta): fluxo separado e opt-in; E6 continua metadata-only.
- 2026-11-18 (IA, proposta): primeiro incremento somente prepara evidência para
  revisão humana; executor de modelo fica fora deste escopo.
- 2026-11-18 (IA, proposta): ferramenta trata texto histórico como dado sem autoridade.
- 2026-11-18 (humano): "Aprovar revisão local" — implementar o escopo apresentado.
- 2026-11-18 (humano): "continua ate finalizar" — concluir o fluxo local e seu fechamento sem novas paradas de rotina.
- A autorização de implementação abrange as decisões rotineiras do plano;
  mudanças nos critérios ou operação com modelo exigem decisão própria.

## e2e

- revisao-conversa-local/1 · passou · T1/T2 verificam bindings/projeto/sessão/mapa, inclusive formato nativo selecionado.
- revisao-conversa-local/2 · passou · whitelist e recusas de JSON duplicado, campos proibidos, Unicode e adulteração.
- revisao-conversa-local/3 · passou · T1 final227/0, limites exatos e excessos; T2 independente451/0.
- revisao-conversa-local/4 · passou · preview inconclusivo/sessão única/revisão obrigatória, recusado pelo gate real com controle positivo.
- revisao-conversa-local/5 · passou · demonstração3trechos/91bytes,8verificações reais; zero executor de modelo e store inativo.
- revisao-conversa-local/6 · passou · distribuição77/0, carga16/0 BASE57787/FULL67062 e gate55arquivos/4359PASS/0FAIL.
Uma revisão completa e uma reverificação restrita, zero bloqueantes e nenhuma ressalva material;
subagente genérico read-only por instrução, sem enforcement.
Relatório: local: docs/audora/e2e/e2e-revisao-conversa-local.md.
Gate completo367s,exit0. Log final: local: docs/audora/depuracao/revisao-conversa-gate-final.log.
Entrega local finalizada pela diretriz humana; sync pós-commit pendente.
READMEs e guia de uso atualizados; checks documentais154/0,32/0,210/0 e16/0.
Guia: local: docs/audora/e2e/entrega-local-contexto-memoria.md.
Sem commit, instalação, inferência ou ativação E9.

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
