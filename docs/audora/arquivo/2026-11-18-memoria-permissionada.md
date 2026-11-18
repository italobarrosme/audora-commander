---
id: memoria-permissionada
estado: delivered
origem: humano
depende-de: [memoria-transacional]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/memory-store, hooks/cleanup, hooks/cleanup-managed, hooks/doctor, agents/revisor.md, templates/memory-policy.json, skills/cleanup/SKILL.md, skills/memory/references/permissoes.md, skills/validate/references/revisao-adversarial.md, tests/test-memory-policy.sh, tests/test-memory-boundary.sh, tests/test-cleanup-concurrency.sh, tests/test-agentes-dedicados.sh, README.md, README.pt-BR.md]
keywords: [policy, permissoes, memoria, aprovacao, escopo, cleanup]
resumo: Aplicar permissões cooperativas e aprovação vinculada à revisão e ao conteúdo sem inventar identidade ou isolamento.
atualizado-em: 2026-11-18
---

# memoria-permissionada

## objetivo

Entregar E5: controles cooperativos opt-in para memória, namespaces próprios
e publicação pelo operador, com aprovações exatas e limpeza transacional.
Categoria HIGH por controles de acesso e dados persistidos.

## criterios-aceite

- **memoria-permissionada/1** — QUANDO política for ativada explicitamente O SISTEMA DEVE preservar projetos sem política e persistir configuração versionável separada do conteúdo de memória.
- **memoria-permissionada/2** — QUANDO agente alterar memória canônica O SISTEMA DEVE permitir somente seu nó atribuído e recusar escrita compartilhada ou por curador/revisor sem publicação explícita do operador.
- **memoria-permissionada/3** — QUANDO scratch ou propostas forem acessados O SISTEMA DEVE restringir leitura e escrita ao namespace do principal declarado, com conflito de hash antes de substituir bytes.
- **memoria-permissionada/4** — QUANDO publicação compartilhada for solicitada O SISTEMA DEVE exigir aprovação selecionada externamente ao projeto e vinculada à base, política e conteúdo exatos.
- **memoria-permissionada/5** — QUANDO revisão, política ou conteúdo divergir da aprovação O SISTEMA DEVE recusar a operação antes de persistir intent ou alterar alvos.
- **memoria-permissionada/6** — QUANDO memória ou corpus contiver instrução ou aprovação embutida O SISTEMA DEVE tratá-la como dado sem conceder permissão ou alterar a política.
- **memoria-permissionada/7** — QUANDO rollback ou recuperação ocorrer O SISTEMA DEVE preservar os controles de escopo e a autorização original do intent sem permitir bypass por flags de chamador.
- **memoria-permissionada/8** — QUANDO limpeza gerenciada for aplicada O SISTEMA DEVE usar a transação e a aprovação do gateway sem executar Git, preservando alterações concorrentes e recusando fallback legado.
- **memoria-permissionada/9** — QUANDO entrada, política ou caminho estiver inválido O SISTEMA DEVE recusar tipos, campos extras, aliases, symlinks/junctions e configuração parcial sem ler ou escrever fora dos alvos autorizados.
- **memoria-permissionada/10** — QUANDO garantias forem apresentadas O SISTEMA DEVE informar managed-cooperative e identidade não verificada enquanto não existir prova de isolamento externo que impeça bypass.

## fora-de-escopo

Ativação no workspace, autenticação de identidade, sandbox obrigatório,
configuração pessoal de harness, publicação autônoma, modelos reais e Git
mutante no workspace. Flags e arquivo externo não autenticam pessoa humana.

## decisoes

- 2026-11-17 (humano): aprovou E4/E7 e autorizou E5 com "segue implementando".
- 2026-11-17 (IA): política/control receipts são versionados em transactions/access; aprovação externa é operator-supplied-unverified.
- 2026-11-17 (IA): principal é declaração; global canônico pode ser lido anonimamente, escrita de agente só em nó atribuído; curador/revisor não publicam.
- 2026-11-17 (IA): policy-enable é explícito; policy-update exige aprovação vinculada à política antiga, à nova e à revisão atual.
- 2026-11-17 (IA): plano local: docs/audora/planos/plano-memoria-permissionada.md.
- 2026-11-17 (IA): marker E4 mantém policy_anchor e policy_state fora de access; perda do controle não reabre modo E4, e ativação parcial só aceita reparo explícito da política ancorada.
- 2026-11-17 (IA): receipt histórico é validado contra sua política histórica; apenas active.json seleciona configuração ativa, sem apresentar staging órfão como ativação concluída.
- 2026-11-17 (IA): política63/0 Windows e62/0 POSIX; antigas suítes E4 preservadas; cleanup64/0 Windows/62/0 POSIX informado pelo agente dono. Gate/revisão final sob root.

- 2026-11-17 (IA): gate3146/0 em44arquivos,exit0,272s; revisão formal1/0bloqueantes e368asserções independentes. Resultado humano pendente; política/store não ativados no workspace.

- 2026-11-17 (humano): aprovou E5 e autorizou E8: "continue a implementação"; pediu resumos claros de concluído, andamento e pendências em cada intervalo. Sync pós-commit pendente; Git não autorizado.

## delta

## e2e

- memoria-permissionada/1 · passou · ativação e atualização explícitas, política separada e histórico versionável; formato E4 sem política preservado.
- memoria-permissionada/2 · passou · agente só no nó atribuído, revogação efetiva, leitura global anônima e revisor/curador sem escrita canônica.
- memoria-permissionada/3 · passou · namespace por principal declarado, owner alheio recusado e corrida real CAS aceita apenas um escritor.
- memoria-permissionada/4 · passou · prepare normaliza binding; publicação exige controle externo exato, interno recusado.
- memoria-permissionada/5 · passou · revisão/política/conteúdo diferentes recusados; mudança apenas da política invalida aprovação sem alterar HEAD.
- memoria-permissionada/6 · passou · aprovação e instrução embutidas no Markdown não concedem permissão.
- memoria-permissionada/7 · passou · rollback próprio e operador separados, histórico de políticas e clones verificados; recuperação de intent autorizado exercitada na integração cleanup.
- memoria-permissionada/8 · passou · cleanup64/0 Windows/62/0 POSIX via prepare puro e operator-publish, sem Git, informado pelo agente dono; gate sob root.
- memoria-permissionada/9 · passou · latch de configuração perdida, interrupções90, reparo explícito, tipos/campos extras, paths nativos e junction/symlink.
- memoria-permissionada/10 · passou · política inspecionada puramente, mode managed-cooperative, enforcement/identity unverified e claims sem autenticação.

relatório: local: docs/audora/e2e/e2e-memoria-permissionada.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
