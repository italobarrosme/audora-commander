---
id: memoria-proveniente
estado: delivered
origem: humano
depende-de: [distribuicao-verificavel]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/memory-provenance, templates/memory-event-schema.json, templates/memory-snapshot-schema.json, skills/memory/references/proveniencia.md, skills/memory/references/registrar-no.md, skills/validate/references/sync.md, tests/test-memory-provenance.sh, tests/test-memory-operations.sh, README.md, README.pt-BR.md]
keywords: [provenance, memoria, hashes, autoria, drift, auditoria]
resumo: Registrar observações verificáveis de alterações da memória sem inventar autoria nem publicar conteúdo sensível.
atualizado-em: 2026-11-18
---

# memoria-proveniente

## objetivo

Entregar E3: proveniência opt-in da memória v1, com revisões identificáveis,
atribuição honesta e evidência sanitizada. Categoria HIGH por dado persistido.

## criterios-aceite

- **memoria-proveniente/1** — QUANDO uma alteração gerenciada for registrada O SISTEMA DEVE persistir evento imutável com ID estável, hashes antes/depois, alvos e referências à revisão anterior sem alterar o conteúdo dos alvos.
- **memoria-proveniente/2** — QUANDO não houver identidade ou sessão confiável O SISTEMA DEVE registrar unknown e separar declarações não verificadas; origem do requisito não identifica o escritor.
- **memoria-proveniente/3** — QUANDO estado legado ou drift externo for observado O SISTEMA DEVE preservar autoria unknown, distinguir baseline de mudança e não atribuir o drift à última sessão.
- **memoria-proveniente/4** — QUANDO houver retry idêntico, snapshot obsoleto, evento adulterado ou bifurcação O SISTEMA DEVE reconhecer o retry concluído ou recusar inconsistências sem sobrescrever eventos.
- **memoria-proveniente/5** — QUANDO alvo for criado ou removido O SISTEMA DEVE representar ausência explicitamente sem inventar hash ou bytes da revisão anterior.
- **memoria-proveniente/6** — QUANDO entradas tiverem caminhos inseguros, tipos inválidos ou dados extras O SISTEMA DEVE recusar a operação sem ler fora da raiz nem persistir conteúdo ou evidência bruta.
- **memoria-proveniente/7** — QUANDO a operação não comprovar publicação ou recuperação O SISTEMA DEVE declarar os limites pós-fato e cooperativos, sem apresentar hashes como backup ou aprovação como verificada.

## fora-de-escopo

Migração automática, ativação neste workspace, identidade confiável, publicação
aprovada, snapshots reversíveis de bytes, locks, transações e rollback (E4/E5).
Nenhum Git mutante, modelo real ou alteração de instalação pessoal.

## decisoes

- 2026-11-17 (humano): autorizou continuar E3/E6 após resultado E1/E2.
- 2026-11-17 (IA): capture/record/observe/verify são opt-in; eventos ficam em docs/audora/provenance e não carregam texto da memória.
- 2026-11-17 (IA): claims são metadados não confiáveis; principal/sessão verificados unknown, aprovação unknown; sessão e evidência somente por digest.
- 2026-11-17 (IA): cadeia global detecta bifurcações, não impede escritores simultâneos; observe diferencia legacy/drift por alvo.
- 2026-11-17 (IA): plano local: docs/audora/planos/plano-memoria-proveniente.md.
- 2026-11-17 (IA): red auxiliar ausente0/1; ancestral junction47/1 e before nativo57/2 reproduzidos, corrigidos e revistos independentemente.
- 2026-11-17 (IA): suíte final59/0 Windows e57/0 POSIX; ledger não ativado neste workspace. Gate conjunto e portão de resultado pendentes.

- 2026-11-17 (IA): gate final 2768/0 em36 arquivos, exit0 (177s); revisão1 + reverificação sem bloqueantes. Resultado humano pendente; ledger/ingestão não ativados.

- 2026-11-17 (humano): aprovou E3/E6 e autorizou E4/E7: "pode seguir". Sync/arquivamento pós-commit pendentes; Git não autorizado.

## delta

## e2e

- memoria-proveniente/1 · passou · capture/record/verify em fixtures, encadeamento e hashes raw sem alterar alvos.
- memoria-proveniente/2 · passou · claims agent/human separados, principal e sessão unknown, sessão somente digest.
- memoria-proveniente/3 · passou · observe mixed legacy/drift, reconciliação explícita e nenhuma atribuição herdada.
- memoria-proveniente/4 · passou · retry mesmo ID, stale recusado, adulteração/fork/incompleto recusados.
- memoria-proveniente/5 · passou · criação/remoção, ausência null e ID Unicode preservado.
- memoria-proveniente/6 · passou · junction Windows e symlink POSIX, tipos/campos/limites e fontes externas explicitamente selecionadas sem aliases.
- memoria-proveniente/7 · passou · publication unverified, approval unknown e modos pós-fato/cooperativo; sem backup, transação ou identidade comprovada.

relatório: local: docs/audora/e2e/e2e-memoria-proveniente.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
