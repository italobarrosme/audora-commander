---
id: dreaming-codex
estado: delivered
origem: humano
depende-de: [piloto-dreaming, dreaming-avaliado]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream, hooks/dream-codex, hooks/dream-codex-profile.pl, hooks/dream-codex.mjs, hooks/dream-publication-lib.pl, templates/dream-evaluation-codex-schema.json, templates/dream-pilot-codex-schema.json, templates/dream-run-codex-schema.json, templates/dream-codex-profile.json, tests/codex-capability-probe.sh, tests/dream-codex-publication-guards.sh, tests/dream-evals-codex.sh, tests/dream-evals-lib.sh, tests/dream-evals.sh, tests/test-dream-codex-e7-edges.sh, tests/test-dream-codex-executor.sh, tests/test-dream-codex-publication.sh, tests/test-dream-codex.sh, tests/test-dream-executor-deadline.sh, tests/test-memory-operations.sh, skills/memory/references/dreaming.md, README.md, README.pt-BR.md]
keywords: [codex, dreaming, executor, protocolo, isolamento]
resumo: Adaptar Dreaming ao Codex com protocolo próprio e preservação do fluxo Claude.
atualizado-em: 2026-11-18
---

# dreaming-codex

## objetivo

Adicionar o Codex escolhido pelo humano ao ciclo de propostas e comparação,
categoria HIGH. Implementação local autorizada pela escolha explícita;
chamadas reais, dados privados e custos dependem de seleção e autorização próprias.

## criterios-aceite

- **dreaming-codex/1** — QUANDO selecionar Codex O SISTEMA DEVE usar provedor e modelo explícitos sem fallback Claude, preservando o contrato e o histórico v1 existentes.
- **dreaming-codex/2** — QUANDO preparar ou invocar o executor Codex O SISTEMA DEVE desativar ferramentas por controle verificável, recusar capacidades ausentes antes de transmitir dados e não tratar sandbox somente leitura como ausência de ferramentas.
- **dreaming-codex/3** — QUANDO ler respostas Codex O SISTEMA DEVE validar seu protocolo próprio, reter evidência bruta vinculada por hash e distinguir erro, truncamento, saída ambígua e resultado desconhecido sem retry automático.
- **dreaming-codex/4** — QUANDO comparar memória pelo Codex O SISTEMA DEVE manter os três casos pareados e suas repetições, separar falha comportamental de infraestrutura e registrar custo e modelo efetivo desconhecidos sem inventar metadados Claude.
- **dreaming-codex/5** — QUANDO receber relatório ou prova Codex O GATE DE PUBLICAÇÃO DEVE recusar promoção, inclusive reetiquetagem simples como v1, preservando recuperação de publicações Claude históricas.
- **dreaming-codex/6** — QUANDO planejar o piloto Codex O SISTEMA DEVE mostrar capacidades e limites reais em leitura pura, sem ativar store, executar modelo ou tratar a escolha de integração como autorização financeira.
- **dreaming-codex/7** — QUANDO distribuir a adaptação O SISTEMA DEVE incluir seus artefatos obrigatórios e preservar carga inicial e regressões Claude, memória e publicação.

## fora-de-escopo

Execução de modelo real nesta entrega; coleta automática de conversas; leitura
ou cópia de credenciais; instalação/mudança de configuração pessoal; publicação
Codex; agendamento E9; preços ou ganho de qualidade presumidos; Git mutante.

## decisoes

- 2026-11-17 (humano): "Adaptar para Codex — já instalado".
- 2026-11-18 (humano): "aprovo" — resultado da implementação experimental aceito.
- 2026-11-18 (humano): ressalva aceita — pilot-plan ainda vincula runners v1;
  o comparador executável E8 vincula corretamente o runner Codex.
- Protocolo Codex separado e versionado; v1 Claude não recebe uniões permissivas.
- Tokens não equivalem a USD; ausência de modelo efetivo não vira resolução.
- Perfil de ferramentas depende de prova técnica da versão local; ausência
  dessa prova interrompe envio, sem reduzir silenciosamente a proteção.
- E9 segue condicionada a piloto real aceito; suporte ao Codex não é esse aceite.

## e2e

Gate local aprovado: 53 arquivos, 3671 PASS/0 FAIL, 335s, exit0.
Executor135/0, comparação Codex53/0, Claude39/0, E7edges19/0 e prazo4/0.
Uma revisão completa e uma reverificação; zero bloqueantes abertos.
Binário Codex real exercitado somente contra servidor fictício127.0.0.1:
tools=[]; nenhuma inferência, autenticação real ou conversa privada.
Ressalva: pilot-plan vincula runners v1; E8 executável vincula o runner Codex.
Plano não autoriza execução; publicação Codex continua indisponível.
Roteiro: local: docs/audora/e2e/e2e-dreaming-codex.md.
Log: local: docs/audora/depuracao/codex-gate-final.log.
Resultado humano aprovado em 2026-11-18; sync pós-commit pendente.
Aceite local sem commit, instalação, piloto real ou ativação operacional.

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
