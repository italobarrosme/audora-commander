---
id: distribuicao-verificavel
estado: delivered
origem: humano
depende-de: [baseline-verificavel]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/doctor, hooks/session-start, install.cmd, install.sh, templates/distribution-manifest.json, templates/harness-capabilities.json, tests/test-installation-integrity.sh, tests/test-installer.sh, tests/test-managed-integration.sh, tests/test-session-start.sh, README.md, README.pt-BR.md]
keywords: [doctor, distribuicao, manifest, integridade, instalacao, capabilities]
resumo: Verificar conteúdo distribuído, capacidades declaradas e resultado dos instaladores sem alterar configurações pessoais.
atualizado-em: 2026-11-18
---

# distribuicao-verificavel

## objetivo

Entregar E1 do roadmap: diagnóstico somente leitura da distribuição e
instaladores que preservam falhas e distinguem integridade de integração.
Categoria MEDIUM, recorte local compatível, sem instalar no ambiente pessoal.

## criterios-aceite

- **distribuicao-verificavel/1** — QUANDO uma distribuição for comparada a manifesto esperado explícito O SISTEMA DEVE detectar ausências, extras e alterações mesmo sob a mesma versão, normalizando apenas CRLF de textos UTF-8.
- **distribuicao-verificavel/2** — QUANDO o manifesto ou a árvore tiver caminho inseguro ou formato inválido O SISTEMA DEVE recusar a verificação sem executar código do alvo nem ler conteúdo externo à superfície autorizada.
- **distribuicao-verificavel/3** — QUANDO não houver prova de integração com o harness O SISTEMA DEVE manter essa capacidade não verificada, separada da integridade dos arquivos.
- **distribuicao-verificavel/4** — QUANDO fonte estiver incompleta ou a CLI filha falhar O SISTEMA DEVE interromper a instalação e preservar o erro real, inclusive exit 7 no wrapper Windows.
- **distribuicao-verificavel/5** — QUANDO a CLI terminar com sucesso O SISTEMA DEVE verificar o destino somente se informado por --verify-path e declarar não verificado quando o caminho não for fornecido.
- **distribuicao-verificavel/6** — QUANDO SessionStart for executado O SISTEMA DEVE informar versão e origem em JSON válido e curto sem inventariar a árvore nem afirmar integração comprovada.
- **distribuicao-verificavel/7** — QUANDO os testes da entrega rodarem O SISTEMA DEVE usar fixtures e CLI falsa sem instalação, modelo real, Git mutante no workspace ou alteração pessoal.

## fora-de-escopo

Reinstalação pessoal, descoberta de installPath por API presumida, assinatura
de release, sandbox obrigatório, migração v1 e bump de versão para ocultar drift.

## decisoes

- 2026-11-16 (humano): aprovou E0 e autorizou avançar para E1/E2.
- 2026-11-16 (IA): dependência baseline atendida pela aprovação humana; seu sync pós-commit continua pendente por restrição Git.
- 2026-11-16 (IA): doctor manifest/check; exits 0 healthy, 1 degraded, 2 invalid, 3 uso/infra. Expected externo é referência escolhida, não assinatura.
- 2026-11-16 (IA): --verify-path é opt-in e não inventa descoberta de cache; testes de instalação nunca chamam a CLI real.
- 2026-11-16 (IA): plano local: docs/audora/planos/plano-distribuicao-verificavel.md.
- 2026-11-16 (IA): implementação pronta e gate conjunto2623/0; aguarda portão de resultado. Cache pessoal apenas inspecionado, continua inválido.

- 2026-11-17 (humano): aprovou E1/E2 e autorizou E3/E6: "pode continuar implementando". Sync/arquivamento pós-commit pendentes; nenhum Git mutante autorizado.

## delta

## e2e

- distribuicao-verificavel/1 · passou · integridade48/0 Windows e50/0 POSIX, drift/ausências/extras/EOL.
- distribuicao-verificavel/2 · passou · tipos, UTF-8 inválido e caminhos externos recusados sem execução do alvo.
- distribuicao-verificavel/3 · passou · fonte íntegra com harness claude sai1/degraded, três integrações unverified.
- distribuicao-verificavel/4 · passou · erros CLI/wrapper/cleanup preservados; fonte incompleta não chama CLI.
- distribuicao-verificavel/5 · passou · installer32/0 Windows, alvo opt-in; CMD completo com CLI falsa.
- distribuicao-verificavel/6 · passou · SessionStart27/0 Windows/POSIX, contexto530B.
- distribuicao-verificavel/7 · passou · gate33 arquivos2623/0, instalações e modelos somente falsos em fixture.
relatório: local: docs/audora/e2e/e2e-distribuicao-verificavel.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
