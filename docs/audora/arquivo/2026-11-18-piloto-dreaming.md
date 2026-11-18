---
id: piloto-dreaming
estado: delivered
origem: humano
depende-de: [dreaming-avaliado]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream, templates/dream-pilot-plan-schema.json, tests/test-dream-pilot.sh, skills/memory/references/dreaming.md, README.md, README.pt-BR.md]
keywords: [dreaming, piloto, preparo, custo, inspecao]
resumo: Preparar um piloto manual revisável sem executar modelos ou ativar operação contínua.
atualizado-em: 2026-11-18
---

# piloto-dreaming

## objetivo

Preparar o piloto real exigido antes de E9, categoria HIGH. A continuação
autorizada cobre a ferramenta de planejamento; entradas reais são selecionadas
pelo humano. Preparação não autoriza transmissão ao provedor ou gasto.

## criterios-aceite

- **piloto-dreaming/1** — QUANDO receber projeto, corpus, alvos e limites explícitos O SISTEMA DEVE gerar plano determinístico vinculado a esses dados, à base e à distribuição sem gravar arquivos, criar locks ou invocar CLI de modelo.
- **piloto-dreaming/2** — QUANDO inspecionar corpus ou memória O SISTEMA DEVE aplicar as mesmas validações da geração E7 e recusar entrada inválida, divergência de projeto ou recuperação pendente sem fallback permissivo.
- **piloto-dreaming/3** — QUANDO apresentar custos O SISTEMA DEVE separar os limites solicitados de geração e avaliação, mostrar seu total exato e distinguir limites do cliente de garantia de cobrança.
- **piloto-dreaming/4** — QUANDO faltar política, store ou runner de avaliação O SISTEMA DEVE explicitar bloqueios de qualificação sem ativá-los e manter compatibilidade de CLI e identidade como não verificadas.
- **piloto-dreaming/5** — QUANDO produzir passos futuros O SISTEMA DEVE distinguir argumentos já conhecidos e artefatos ainda necessários, sem encadear execução, publicar, agendar ou tratar o plano como autorização.
- **piloto-dreaming/6** — QUANDO carregar o framework ou executar run/show legados O SISTEMA DEVE preservar seus contratos e a carga inicial, mantendo a preparação como operação explícita em referência fria.

## fora-de-escopo

Execução ou instalação de CLI; leitura de chaves/configuração pessoal;
ingestão de fontes não selecionadas; ativação de store/política; publicação;
agendamento, retenção, retry ou lease E9; alegações de qualidade real.

## decisoes

- 2026-11-17 (humano): "aprovo" — resultado da preparação aceito.
- 2026-11-17 (humano): "aprovado pode seguir" aprova E8 e sua continuação.
- O plano reutiliza o validador E7 antes de qualquer criação de diretório.
- O humano respondeu "nao entendi" ao pedido antecipado de transcrições.
  Foi explicado que são registros de conversas com agentes; seleção de dados
  reais fica para depois. A implementação usa somente fixtures locais.
- E9 continua condicionado a piloto real aceito; aprovação da ferramenta não
  equivale a aprovação financeira ou ao envio de memória para o provedor.

## validacao

Gate completo Windows3388/0,47 arquivos,279s, exit0. Nova suíte128/0 em
Windows e Ubuntu WSL; regressão E7 isolada64/0. Carga inicial preservada.
Uma passagem e uma reverificação; diagnóstico PT corrigido, zero bloqueantes.
Corpus/snapshot compartilhados, inspeção sem CLI nem gravação e custos exatos.
Relatório: local: docs/audora/e2e/e2e-piloto-dreaming.md.
Log: local: docs/audora/depuracao/piloto-gate.log.
Resultado humano aprovado; sync pós-commit pendente. Nenhum piloto real executado.

## prontidao-do-teste-real

2026-11-17: inspeção encontrou Codex CLI instalado, mas Claude CLI e credencial
não disponíveis. O humano escolheu adaptar para Codex; implementação registrada
no nó dreaming-codex. Dados reais permanecem
não selecionados. Diagnóstico: local: docs/audora/e2e/preparacao-piloto-real.md.

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
