---
id: evolucao-contexto-memoria
estado: planned
origem: humano
depende-de: []
arquivos: []
keywords: [contexto, memoria, dreaming, concorrencia, distribuicao, auditoria]
resumo: Evoluir contexto, distribuição e memória até Dreaming avaliado, por entregas independentes.
atualizado-em: 2026-11-18
---

# evolucao-contexto-memoria

## objetivo

Evoluir o Audora a partir da auditoria de contexto, memória e Dreaming,
preservando Markdown versionado e introduzindo controles verificáveis por etapas.
Categoria HIGH: as entregas alteram dados persistidos e permissões.
Após o planejamento, o humano autorizou seguir implementando. E0–E8
estão aprovadas, assim como a preparação do piloto. O teste real continua pendente.
Adaptação Dreaming ao Codex escolhido pelo humano implementada e aprovada
em 2026-11-18, com ressalva: docs/audora/arquivo/2026-11-18-dreaming-codex.md.
Preparo com somente a conversa selecionada demonstrou0eventos elegíveis;
revisão semântica de sessão única exige fluxo próprio. E9 não foi iniciado.
Revisão local por trechos implementada: gate55arquivos/4359PASS/0FAIL;
entrega local finalizada: docs/audora/arquivo/2026-11-18-revisao-conversa-local.md.
As próximas entregas mantêm seus scopes,
planos e portões independentes, sem migração ou instalação pessoal implícita.

## criterios-aceite

- **evolucao-contexto-memoria/1** — QUANDO uma instalação for verificada O SISTEMA DEVE distinguir integridade dos artefatos e capacidades comprovadas no ambiente.
- **evolucao-contexto-memoria/2** — QUANDO conhecimento for consultado O SISTEMA DEVE excluir invalidados, limitar a resposta e preservar referências e dependências históricas.
- **evolucao-contexto-memoria/3** — QUANDO uma alteração gerenciada for persistida O SISTEMA DEVE registrar identidade disponível, sessão, operação, evidências e hashes anterior e posterior sem inventar proveniência legada.
- **evolucao-contexto-memoria/4** — QUANDO escritores gerenciados disputarem a mesma revisão O SISTEMA DEVE aceitar no máximo uma alteração, recuperar interrupções entre clientes gerenciados e interromper a recuperação ao detectar drift externo.
- **evolucao-contexto-memoria/5** — QUANDO memória compartilhada for publicada O SISTEMA DEVE exigir aprovação vinculada à base e ao conteúdo exatos e informar o nível real de isolamento.
- **evolucao-contexto-memoria/6** — QUANDO transcrições autorizadas forem ingeridas O SISTEMA DEVE deduplicar eventos, preservar evidências sanitizadas e distinguir uso cumulativo de uso por chamada.
- **evolucao-contexto-memoria/7** — QUANDO um lote Dreaming for executado O SISTEMA DEVE produzir propostas com evidências, prevalência e revisão independente, sem publicar memória.
- **evolucao-contexto-memoria/8** — QUANDO uma proposta for candidata à publicação O SISTEMA DEVE apresentar avaliação da memória atual versus candidata e permitir rejeição ou rollback auditável.
- **evolucao-contexto-memoria/9** — QUANDO a evolução for distribuída O SISTEMA DEVE preservar projetos legados e manter migração, ingestão e agendamento como ações explícitas.

## fora-de-escopo

Publicação autônoma; serviço multiusuário; banco vetorial; leitura dos bancos
internos de memória dos harnesses; coleta de todos os projetos; instalação ou
alteração de configurações pessoais durante o planejamento; Git mutante sem
autorização específica. Redesenho de todo o processo Audora não faz parte disso.

## decisoes

- 2026-11-16 (humano): "PODE SEGUIR IMPLEMENTANDO" — início de E0; autorização Git continua específica por operação.
- 2026-11-16 (humano): solicitou plano de implementação das melhorias da auditoria.
- 2026-11-16 (IA, proposta): dez entregas independentes; só a primeira recebe mapa detalhado agora. Roadmap: local: docs/audora/planos/plano-evolucao-contexto-memoria.md.
- 2026-11-16 (IA, proposta): Markdown versionado permanece canônico; pasta operacional ignorada não será a única fonte de memória ou proveniência publicada.
- 2026-11-16 (IA, proposta): distinguir legacy, managed-cooperative e enforced-verified; o último depende de prova de isolamento externo ao prompt.
- 2026-11-16 (IA, proposta): não ampliar silenciosamente aprendizados-escopo, porte-multi-harness, status-retomada ou cerimonia-enxuta; cada sobreposição será recortada no scope correspondente.

## delta

- ADICIONADO (2026-11-17): aprovação humana de E1/E2 e autorização de E3/E6; planos próprios, sem ativação de ingestão, migração ou Git implícita.

## e2e

pendente

## feedback-reprovacao
