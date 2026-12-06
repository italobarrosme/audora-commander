---
id: perfil-codex-sem-avisos
estado: delivered
origem: humano
depende-de: [propostas-codex-integradas, compatibilidade-login-codex]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, templates/dream-codex-profile.json, hooks/dream-codex.mjs, tests/codex-capability-probe.sh, tests/test-dream-codex-executor.sh]
keywords: [codex, perfil, avisos, jsonl, compatibilidade]
resumo: Eliminar dois avisos conhecidos do perfil Codex sem aceitar eventos de erro como resposta válida.
atualizado-em: 2026-11-18
---

# perfil-codex-sem-avisos

## objetivo

Corrigir o perfil após a primeira execução autenticada: o CLI suportado
emitiu avisos como eventos de erro antes do turno. O parser os recusou
corretamente. Categoria HIGH por alterar o contrato público do executor.

## criterios-aceite

- **perfil-codex-sem-avisos/1** — QUANDO montar a receita O SISTEMA DEVE desabilitar multi_agent pela chave atual, remover o alias collab e suprimir apenas o aviso de flags experimentais, mantendo os controles de ferramentas e descoberta de skills existentes.
- **perfil-codex-sem-avisos/2** — QUANDO receber eventos de erro O SISTEMA DEVE continuar recusando o transporte, preservar os artefatos e o status inválido da tentativa real e não remover avisos do bruto ou disparar outra inferência para validar a correção.
- **perfil-codex-sem-avisos/3** — QUANDO validar a correção O SISTEMA DEVE demonstrar a configuração efetiva em fixtures, ausência dos dois avisos observados na prova nativa sem inferência, ferramentas ausentes, novo fingerprint e gate completo com revisão independente.

## fora-de-escopo

Relaxar parser, reescrever o bruto/status real, aplicar proposta, mudar
configuração pessoal/auth, instalar, fazer nova inferência, publicar, agendar
ou alterar Git. Uma nova tentativa real fica fora deste incremento.

## decisoes

- 2026-11-18 (humano): "pronto", login confirmado; continuação do piloto aprovado.
- 2026-11-18 (IA): uma tentativa CLI retornou invalid-response/2; warnings
  collab-deprecated e skip_host_skill_discovery antes de turn.started.
- 2026-11-18 (IA): docs oficiais confirmam features.multi_agent e
  suppress_unstable_features_warning; corrigir só template do perfil.
- 2026-11-18 (IA): manter skip_host_skill_discovery=true; não alterar guard,
  auth ou validação do JSONL para converter a tentativa inválida em sucesso.

## e2e

- perfil-codex-sem-avisos/1 · passou · RED177/3→GREEN180/0, chaves exatas e controles anteriores preservados.
- perfil-codex-sem-avisos/2 · passou · parser inalterado, erro de startup recusado; raw/run reais e hashes intocados, nenhuma nova inferência.
- perfil-codex-sem-avisos/3 · passou · nativeRED1→GREEN0 sem inferência; tools[], novo CAP e gate59/5938PASS/0FAIL/561s/exit0.
Revisão:1passagem, zero bloqueantes, sem recheck; agente genérico read-only
não garantido pelo harness. Resultado do gate anexado pela sessão autora.
Relatório: local: docs/audora/e2e/e2e-perfil-codex-sem-avisos.md.
CAP atual: local: docs/audora/depuracao/codex-profile-warnings-capability.json.
Correção concluída sem commit. Não houve segunda tentativa autenticada.

## feedback-reprovacao

