---
id: dreaming-avaliado
estado: delivered
origem: humano
depende-de: [dreaming-propostas, memoria-proveniente, memoria-permissionada]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream-publication-lib.pl, hooks/memory-store, templates/dream-evaluation-profile.json, templates/dream-evaluation-schema.json, tests/dream-evals-codex.sh, tests/dream-evals-lib.sh, tests/dream-evals.sh, tests/dream-publication-pure.sh, tests/test-dream-evals.sh, tests/test-dream-publication.sh, tests/evals/_dream/README.md, README.md, README.pt-BR.md]
keywords: [dreaming, evals, holdout, qualificacao, publicacao]
resumo: Comparar decisões de memória antes e depois de uma proposta sem publicar automaticamente.
atualizado-em: 2026-11-18
---

# dreaming-avaliado

## objetivo

Entregar E8, categoria HIGH: comparação manual e limitada de uma proposta E7,
com evidência independente e portão de publicação ligado à revisão exata.
A autorização continuada do usuário cobre escopo e implementação desta etapa.

## criterios-aceite

- **dreaming-avaliado/1** — Quando receber proposta e run E7 íntegros, o avaliador deverá comparar os
   mesmos três casos independentes nos braços baseline/candidate, com três
   repetições, sem enviar a oracle ao modelo (`dreaming-avaliado/1`).
- **dreaming-avaliado/2** — Quando executar offline-contract, o avaliador deverá registrar relatório
   explicitamente offline, jamais apto à promoção (`dreaming-avaliado/2`).
- **dreaming-avaliado/3** — Quando houver erro de transporte, identidade incompatível, timeout ou
   resultado pago desconhecido, o avaliador deverá separar infraestrutura de
   reprovação comportamental e impedir repetição automática (`dreaming-avaliado/3`).
- **dreaming-avaliado/4** — Quando calcular métricas, o avaliador deverá preservar desconhecidos como
   null, distinguir custos de tarefa/Dream e declarar piloto sem significância
   estatística (`dreaming-avaliado/4`).
- **dreaming-avaliado/5** — Quando avaliar, o runner deverá preservar memória, Git, configuração e
   demais arquivos do projeto e detectar efeitos fora de seu diretório de
   evidência (`dreaming-avaliado/5`).
- **dreaming-avaliado/6** — Quando emitir evidência, o relatório deverá vincular proposta, base, patch,
   política, plugin, fixtures, executor, modelo e respostas por digest; somente
   comparação completa com redução estrita de falhas, sem regressão e com
   todas as tentativas candidate dos casos obrigatórios aprovadas poderá
   receber qualified, ainda exigindo aprovação humana (`dreaming-avaliado/6`).

- **dreaming-avaliado/7** — Quando publicar proposta Dreaming, o gateway deverá exigir política ativa,
   base atual, avaliação qualificada e aprovação externa vinculada à proposta,
   avaliação e política exatas, recusando offline e alterações incompatíveis
   antes de escrever alvos (`dreaming-avaliado/7`).
- **dreaming-avaliado/8** — Quando recuperar ou reverter publicação, o gateway deverá verificar provas
   canônicas históricas sem depender de .audora, preservar rollback auditável e
   contar somente publicações/reversões observadas, mantendo rejeições sem
   evidência como null (`dreaming-avaliado/8`).

## fora-de-escopo

Chamadas pagas nesta implementação; ativação de política/memória no projeto;
publicação automática; instalação de CLI; alegações de ganho de qualidade real;
substituição dos quatro evals legados; autenticação de identidade do operador.

## decisoes

- Holdout sintético estático independente do corpus; raízes de geração são
  recuperadas do corpus validado pelo run E7, nunca inferidas de contagens.
- A avaliação mede decisões sobre memória em protocolo sem ferramentas;
  não reproduz o desempenho geral dos workflows legados.
- Identidade declarada pelo CLI permanece cooperativa e não autenticada.
- Adapter evaluator exige modelo datado, CLI >=2.1.286, flags tool-free e
  versão/SHA do executável fixados; os custos são estimativas do cliente.
- O runner não reenvia chamadas de resultado desconhecido. Eventuais retries
  internos do CLI/provedor permanecem fora desse contrato; timeout/orçamento
  limitam a execução, sem constituir garantia de cobrança exata.

## validacao

Gate completo Windows: 3.258 PASS/0 FAIL, 46 arquivos, 247s, exit0.
Avaliador Windows39/0 e POSIX WSL39/0; publicação Windows65/0.
Uma passagem adversarial e uma reverificação: dois bloqueantes corrigidos,
zero abertos. Ressalva: manifesto inicial do runner sem comparação final;
publicação fresh exige distribuição atual idêntica, sem bypass demonstrado.
Relatório e roteiro: local: docs/audora/e2e/e2e-dreaming-avaliado.md.
Log: local: docs/audora/depuracao/e8-gate.log.
Resultado aprovado pelo humano: "aprovado pode seguir". Sync pós-commit pendente.
Sem ativação, modelo real, instalação ou Git mutante neste workspace.

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
