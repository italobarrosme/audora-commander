---
id: propostas-codex-integradas
estado: delivered
origem: humano
depende-de: [propostas-conversa-local]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/session-review-codex, hooks/session-review, hooks/dream, hooks/dream-codex.mjs, hooks/doctor, templates/session-review-codex-request-schema.json, templates/session-review-codex-run-schema.json, templates/session-review-drafts-schema.json, templates/dream-codex-profile.json, tests/test-session-review-codex.sh, tests/test-dream-codex-executor.sh, tests/test-dream-codex-stop-reason.sh, tests/codex-capability-probe.sh, tests/test-memory-operations.sh, skills/memory/references/session-review.md, README.md, README.pt-BR.md]
keywords: [codex, propostas, conversa, citacoes, executor]
resumo: Integrar a prévia verificada ao executor Codex para produzir rascunhos citados revisáveis.
atualizado-em: 2026-11-18
---

# propostas-codex-integradas

## objetivo

Ligar a revisão local ao executor Codex existente: preparar um pedido apenas
com os trechos selecionados, executar explicitamente e validar os rascunhos
antes de empacotá-los. Categoria HIGH por ampliar contrato público.

## criterios-aceite

- **propostas-codex-integradas/1** — QUANDO preparar o pedido O SISTEMA DEVE verificar a prévia integral contra suas fontes e exportar somente o hash e os trechos selecionados, com índices de citação e limites explícitos, sem chamar modelo ou abrir o caminho histórico do manifesto.
- **propostas-codex-integradas/2** — QUANDO executar o pedido O SISTEMA DEVE exigir envio explícito da prévia revisada, modelo, CLI, home, recibo de capacidade e timeout, reutilizar o executor Codex sem ferramentas e recusar configuração ou capacidade incompatível antes da inferência.
- **propostas-codex-integradas/3** — QUANDO receber uma resposta O SISTEMA DEVE validar o transporte completo e o objeto estrito de propostas, vincular rascunhos ao hash da prévia e reutilizar os limites e citações de session-review propose, aceitando lista vazia e recusando fontes alteradas ou resposta inválida sem emitir pacote válido.
- **propostas-codex-integradas/4** — QUANDO concluir uma execução O SISTEMA DEVE registrar vínculos de pedido, prévia, resposta bruta, perfil, modelo solicitado e pacote, distinguir execução do CLI de inferências efetivas desconhecidas e manter revisão humana, sessão única, generalização não demonstrada e publicação indisponível.
- **propostas-codex-integradas/5** — QUANDO preparar ou executar O SISTEMA DEVE preservar entradas e memória canônica, impedir overwrite e caminhos com links ou fora da raiz para artefatos, tratar texto histórico como dado não confiável e não instalar, configurar autenticação, publicar memória, agendar ou executar Git.
- **propostas-codex-integradas/6** — QUANDO distribuir a integração O SISTEMA DEVE preservar os comandos locais e contratos E6/E7/E8 existentes, carregar a documentação sob demanda e demonstrar testes de sucesso, erro, limites e integração com CLI fictício, distinguindo essa evidência de um piloto com modelo real.

## fora-de-escopo

Inferência real nesta implementação, leitura/cópia de credenciais, instalação
ou mudanças em configuração pessoal; publicação/ativação de memória, E9,
novas conversas, alteração de permissões e commit/push desta etapa.
O pacote pode conter recomendações ruins; citações não comprovam sua qualidade.

## decisoes

- 2026-11-18 (humano): "vamos integrar"; continuidade das instruções anteriores
  "continua ate finalizar" e do piloto restrito a esta conversa do Audora.
- 2026-11-18 (IA): fluxo Audora fonte seguido manualmente; ferramenta Skill
  não disponível neste harness. Manter artefatos de escopo/plano e evidências,
  usando a autorização de continuidade já dada para as fases intermediárias.
- 2026-11-18 (IA): prepare é local; run exige envio explícito e usa o adapter
  existente. Novo papel muda o fingerprint: recibos antigos deixam de valer.
- 2026-11-18 (IA): pacotes locais continuam com model_calls=0 por operação;
  recibo do executor separa uma execução CLI e inferências efetivas desconhecidas.
- 2026-11-18 (IA): delta consolidado no sync — primeiro gate revelou falha no teste
  de limite do executor. Debug em fixture demonstrou causa terminal sobrescrita
  pelo timer durante encerramento lento; corrigir sem alterar contrato ou limites,
  adicionando regressão e mantendo timeout explícito1s separado dos casos normais15s.

## e2e

- propostas-codex-integradas/1 · passou · integração851/0; preparo real3trechos/91bytes, fontes e memória preservadas, sem envio.
- propostas-codex-integradas/2 · passou · flags/CAP por papel antes da execução; prova nativa final tools[]/exit0, sem inferência.
- propostas-codex-integradas/3 · passou · integração851/0, JSON estrito/citações/limites/drift e lista vazia pelo propose real.
- propostas-codex-integradas/4 · passou · hashes/recibos e raw parcial; cli_dispatches separado de modelo/custo desconhecidos.
- propostas-codex-integradas/5 · passou · canário61/0; write-once, caminhos restritos, fontes e memória canônica preservadas.
- propostas-codex-integradas/6 · passou · gate59arquivos/5893PASS/0FAIL,438s,exit0; regressãoT3 RED13/2→GREEN15/0, executor135/0.
Revisão:1passagem+1recheck restrito, zero bloqueantes remanescentes.
Relatório: local: docs/audora/e2e/e2e-propostas-codex-integradas.md.
Implementação local concluída; novo trabalho permanece sem commit.
Ressalvas: revisão genérica sem enforcement read-only; controles cooperativos,
sem autenticar aprovação humana ou isolar escritores externos. Qualidade de
modelo real não foi avaliada; nenhuma proposta foi aplicada à memória.
Registrar esses limites não equivale a aceite humano de conteúdo ou publicação.

## feedback-reprovacao

