---
id: runtime-home-codex
estado: delivered
origem: humano
depende-de: [compatibilidade-login-codex, perfil-codex-sem-avisos]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream-codex.mjs, tests/test-dream-codex-executor.sh, tests/codex-capability-probe.sh]
keywords: [codex, runtime, home, cache, metadados]
resumo: Reconhecer por metadados o estado nativo gerado pelo CLI no home dedicado sem carregar configurações pessoais.
atualizado-em: 2026-11-18
---

# runtime-home-codex

## objetivo

Permitir reutilizar o home dedicado após a primeira execução do CLI suportado.
Preflight da confirmação recusou caches gerados pelo próprio runtime, antes
de inferência. HIGH por tocar a fronteira de isolamento do executor.

## criterios-aceite

- **runtime-home-codex/1** — QUANDO o home contiver estado nativo conhecido O SISTEMA DEVE admitir somente .sandbox como diretório, installation_id como arquivo regular de36bytes e os arquivos regulares goals_1.sqlite, logs_2.sqlite, memories_1.sqlite e queue_1.sqlite com seus sufixos vazio, -shm e -wal, sem abrir seu conteúdo.
- **runtime-home-codex/2** — QUANDO os nomes conhecidos tiverem tipo/tamanho inadequado, forem links ou houver nomes não permitidos O SISTEMA DEVE recusar antes da inferência, preservando os controles de configuração, instruções, extensões e marcadores vazios de autenticação existentes.
- **runtime-home-codex/3** — QUANDO validar a compatibilidade O SISTEMA DEVE preservar entradas e estado, testar casos isolados e coexistentes com dados fictícios, renovar CAP e demonstrar ferramentas ausentes, aceitação dos metadados reais e gate completo sem ler bancos ou credenciais.

## fora-de-escopo

Abrir/copiar SQLite ou auth, apagar/mover caches, aceitar versão desconhecida
por glob, carregar configuração pessoal, alterar features/permissões,
normalizar erros do transporte, publicar memória, instalar ou alterar Git.

## decisoes

- 2026-11-18 (IA): preflight da confirmação bloqueou antes de novo dispatch;
  total permanece1CLIreal, primeira tentativa preservada.
- 2026-11-18 (IA): inventário real somente por Name/Length/PSIsContainer;
  nomes/tipos agora descritos são o conjunto finito observado no CLI suportado.
- 2026-11-18 (IA): criar banco não comprova ativação de features de memória;
  flags continuam desabilitadas e o catálogo permanece sem ferramentas.
- 2026-11-18 (IA): guard de metadados é cooperativo, não sandbox contra
  escritor externo. Não abrir conteúdos para tentar provar origem/confiança.

## e2e

Critérios /1 e /2: RED266/2 e GREEN268/0; /3: native/probe0,
revisão1passagem/0bloqueantes e gate59arquivos/6026PASS/0FAIL/exit0 em748s,
com4jobs. Gate inicial635s teve1falha no timeout Claude com CLI falso;
causa não provada, fontes/asserts inalterados. Log anterior preservado.
Evidência local: docs/audora/e2e/e2e-runtime-home-codex.md.

## feedback-reprovacao

