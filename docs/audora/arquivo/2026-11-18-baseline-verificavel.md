---
id: baseline-verificavel
estado: delivered
origem: humano
depende-de: []
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, tests/run.cmd, tests/lib.sh, tests/evals-lib.sh, tests/evals.sh, tests/evals/README.md, tests/evals/_dream/README.md, tests/test-assertions.sh, tests/test-evals-graders.sh, tests/test-evals-isolation.sh, tests/test-suite-platform.sh, tests/test-prd-foto.sh, tests/test-memoria-integra.sh, README.md, README.pt-BR.md]
keywords: [baseline, testes, windows, bash, isolamento, assercoes]
resumo: Estabelecer execução reproduzível da suíte e isolamento verificável antes da evolução da memória.
atualizado-em: 2026-11-18
---

# baseline-verificavel

## objetivo

Estabelecer uma baseline confiável de testes, launcher Windows e isolamento
dos evals antes das mudanças de distribuição e memória. Categoria MEDIUM:
lógica nova e vários arquivos, sem migração, auth ou efeito externo.
Escopo e plano aprovados pelo pedido de implementação em 2026-11-16.

## criterios-aceite

- **baseline-verificavel/1** — QUANDO as três falhas observadas na auditoria forem investigadas O SISTEMA DEVE ter reprodução e causa demonstrada antes da correção, preservando os contratos de apresentação.
- **baseline-verificavel/2** — QUANDO asserções verificarem conteúdo presente ou ausente O SISTEMA DEVE produzir o resultado correto com texto UTF-8, LF e CRLF, pequeno ou maior que o buffer do pipe.
- **baseline-verificavel/3** — QUANDO o launcher Windows iniciar a suíte O SISTEMA DEVE usar Git Bash identificado, preservar o código do filho e informar ambiente ausente ou incompatível.
- **baseline-verificavel/4** — QUANDO um eval alterar conteúdo, caminho, tipo, destino de symlink ou bit executável suportado de arquivo rastreado ou não ignorado na raiz protegida O SISTEMA DEVE detectar a alteração mesmo se o git status textual não mudar.
- **baseline-verificavel/5** — QUANDO a suíte offline for executada O SISTEMA DEVE terminar com zero falhas no ambiente suportado, sem chamar modelo real nem alterar arquivos originais fora do escopo.
- **baseline-verificavel/6** — QUANDO a entrega for validada O SISTEMA DEVE documentar comandos e limitações reais de Windows e Unix sem declarar suporte a WSL não verificado.

## fora-de-escopo

Corrigir instalação real; alterar skills globais; migrar memória; executar
eval pago; remover emojis ou afrouxar contratos para obter verde; adicionar
suporte WSL; commit, branch ou merge sem autorização explícita.

## decisoes

- 2026-11-16 (humano): "aprovado vamos seguir" — resultado de E0 aprovado e avanço para E1/E2 autorizado. Sync/arquivo pós-commit fica pendente, sem autorização Git implícita.
- 2026-11-16 (IA): estado delivered reflete a aprovação dos seis critérios; este arquivo permanece na pasta atual até o sync/arquivamento autorizado, sem prender WIP ao commit.
- 2026-11-16 (humano): "PODE SEGUIR IMPLEMENTANDO" — autorizou executar o plano; sem autorização para Git mutante ou instalação pessoal.
- 2026-11-16 (humano): pediu plano das melhorias após a auditoria.
- 2026-11-16 (IA, proposta): primeira entrega do roadmap evolucao-contexto-memoria. Plano: local: docs/audora/planos/plano-baseline-verificavel.md.
- 2026-11-16 (IA, proposta): pipefail com grep -q é hipótese a testar, não causa estabelecida das três falhas.
- 2026-11-16 (IA, proposta): preservar a distinção entre suíte offline e evals com modelo; usar executáveis falsos nos testes de efeito externo.
- 2026-11-16 (IA): implementação e evidência automatizada concluídas; aguarda portão humano de resultado, sem sync/arquivo/commit implícito.
- 2026-11-16 (IA): comparação literal Bash corrige o defeito demonstrado do grep; snapshots detectam drift entre observações, sem promessa de lock/sandbox.

## delta

## e2e

- baseline-verificavel/1 · passou · diagnóstico e originais corrigidos 81/0 e 30/0, preservando apresentação.
- baseline-verificavel/2 · passou · asserções literais: red 27/11, green 38/0.
- baseline-verificavel/3 · passou · .cmd nativo em fixture 21/0 e launcher real no gate, exits 0/1/7 e erro 3.
- baseline-verificavel/4 · passou · isolamento 32/0 Windows e 34/0 POSIX em Linux via WSL, incluindo drift, Junction e tipos inválidos.
- baseline-verificavel/5 · passou · gate 2.437 PASS / 0 FAIL, 30 arquivos, exit 0, clientes de modelo falsos.
- baseline-verificavel/6 · passou · documentação EN/PT e escopo do snapshot atualizados.
relatório: local: docs/audora/e2e/e2e-baseline-verificavel.md
Validação CLI real do launcher; fluxo de modelo real não executado, fora de E0.

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
