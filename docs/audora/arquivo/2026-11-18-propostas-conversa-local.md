---
id: propostas-conversa-local
estado: delivered
origem: humano
depende-de: [revisao-conversa-local]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/session-review, hooks/doctor, templates/session-review-drafts-schema.json, templates/session-review-proposals-schema.json, tests/test-session-review-proposals.sh, tests/test-session-review-verify.sh, tests/test-memory-operations.sh, skills/memory/references/session-review.md, README.md, README.pt-BR.md]
keywords: [propostas, conversa, previa, verificacao, citacoes]
resumo: Verificar a prévia completa e preparar propostas locais assistidas com citações rastreáveis.
atualizado-em: 2026-11-18
---

# propostas-conversa-local

## objetivo

Entregar o primeiro passo depois dos commits: propostas locais assistidas a
partir de prévia íntegra. O operador ou assistente desta sessão fornece o
rascunho; o comando confere e registra o pacote, sem despachar outro modelo.
Categoria HIGH por ampliar o contrato público. Não alegar geração autônoma.

## criterios-aceite

- **propostas-conversa-local/1** — QUANDO verificar uma prévia O SISTEMA DEVE reconstruí-la das fontes originais, comparar todo seu conteúdo e retornar hash dos bytes verificados sem criar ou alterar arquivos.
- **propostas-conversa-local/2** — QUANDO preparar propostas O SISTEMA DEVE exigir rascunho explícito vinculado ao hash da prévia verificada e recusar adulteração, campos extras ou fontes divergentes antes de publicar saída.
- **propostas-conversa-local/3** — QUANDO validar uma proposta O SISTEMA DEVE conferir citações somente aos trechos verificados, limitar a cinco propostas, oito citações únicas por proposta, dois mil bytes por campo e dezesseis mil bytes totais de texto, aceitando também ausência de propostas.
- **propostas-conversa-local/4** — QUANDO emitir o pacote O SISTEMA DEVE preservar observação, interpretação, recomendação e limitações como texto não confiável, com revisão humana obrigatória, sessão única, generalização não demonstrada e publicação indisponível.
- **propostas-conversa-local/5** — QUANDO verificar ou preparar propostas O SISTEMA DEVE preservar inputs e memória canônica, tratar instruções históricas como dados e operar sem rede, modelo, Git, ativação de store ou agendamento.
- **propostas-conversa-local/6** — QUANDO distribuir a extensão O SISTEMA DEVE manter prepare compatível, a referência sob demanda e os contratos E6/E7/Codex existentes, com testes de erro, fronteira e integração.

## fora-de-escopo

Inferência externa, autenticação, escolha/preço de modelo, patch ou aplicação
de memória, qualificação/publicação Codex, comparação entre sessões e E9.
Um pacote citado não comprova a correção da interpretação ou novidade.
Não commitar esta nova etapa com a autorização restrita às entregas anteriores.

## decisoes

- 2026-11-18 (humano): "commit oq ja terminamos e vamos seguir o passo a passo".
- Os commits57f60c6/64337cb concluíram o lote anterior. Este passo novo começa
  pela verificação pura e pelo preparo local de rascunhos, sem modelo adicional.
- Índices de citação começam em1 e são ligados ao hash integral da prévia;
  o pacote expande linhas, campo, offsets e hashes para leitura humana.
- Lista vazia é resultado válido; não inventar aprendizados para preencher saída.
- Texto citado e rascunho continuam dados sem autoridade ou aprovação autenticada.

## e2e

- propostas-conversa-local/1 · passou · verify independente426/0 e demonstração real sem alterar fontes.
- propostas-conversa-local/2 · passou · propose230/0, vínculos/campos/dados adulterados recusados.
- propostas-conversa-local/3 · passou · limites exatos e excessos, citações únicas e pacote vazio válido.
- propostas-conversa-local/4 · passou · demonstração1nota433bytes/2citações, status inconclusivo e gate puro recusa2.
- propostas-conversa-local/5 · passou · fontes/MEMORY/PRD/CHANGELOG com hashes preservados, sem executor externo.
- propostas-conversa-local/6 · passou · gate57arquivos/5019PASS/0FAIL,418s,exit0; prepare e E6/E7/Codex preservados.
Revisão1passagem/0bloqueantes; ressalva de cobertura dinâmica em propose registrada.
Relatório: local: docs/audora/e2e/e2e-propostas-conversa-local.md.
Passo local concluído; atualizações desta etapa permanecem sem commit.
Commits anteriores57f60c6/64337cb preservados. Ressalva documentada, sem inferir
aceite humano de conteúdo ou autorização para modelo/publicação.
