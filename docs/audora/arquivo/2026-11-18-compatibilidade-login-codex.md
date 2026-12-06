---
id: compatibilidade-login-codex
estado: delivered
origem: humano
depende-de: [propostas-codex-integradas]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream-codex.mjs, tests/test-dream-codex-executor.sh, tests/codex-capability-probe.sh]
keywords: [codex, login, locks, compatibilidade, isolamento]
resumo: Aceitar somente os marcadores vazios regulares de trava que o login Codex cria no home dedicado.
atualizado-em: 2026-11-18
---

# compatibilidade-login-codex

## objetivo

Corrigir a incompatibilidade observada ao continuar o piloto: login normal
do Codex cria auth.lock e auth.json.lock vazios e regulares no home dedicado,
recusados pelo guard atual. Categoria HIGH por fronteira de autenticação.

## criterios-aceite

- **compatibilidade-login-codex/1** — QUANDO o home contiver auth.lock ou auth.json.lock O SISTEMA DEVE aceitá-los somente como arquivos regulares vazios, sem abrir seu conteúdo, alterar ou remover os marcadores.
- **compatibilidade-login-codex/2** — QUANDO um marcador tiver conteúdo, for diretório ou link O SISTEMA DEVE recusar o home antes de qualquer inferência, preservando a recusa das configurações, instruções e extensões pessoais existentes.
- **compatibilidade-login-codex/3** — QUANDO distribuir a correção O SISTEMA DEVE preservar as APIs e os limites do executor, invalidar capacidade anterior pela mudança de fingerprint e demonstrar regressões e nova prova nativa sem inferência ou leitura/cópia de credenciais.

## fora-de-escopo

Aceitar configuração pessoal, liberar glob de arquivos, ler auth ou locks,
remover travas, copiar credenciais, instalar, mudar modelo/provedor, publicar
memória, agendar ou alterar Git. Esta correção não autentica o piloto.

## decisoes

- 2026-11-18 (humano): continuação "pode seguindop" inclui resolver pré-requisitos
  concretos do piloto sem ampliar a seleção ou a configuração pessoal.
- 2026-11-18 (IA): observação nativa por metadados: auth.lock e auth.json.lock,
  ambos Length0/Attributes32 após login; probe retornou incompatible-home/3.
- 2026-11-18 (IA): manter controles existentes; exceção exata apenas para dois
  nomes e forma vazia regular. Não ler ou remover marcadores para contornar guard.

## e2e

- compatibilidade-login-codex/1 · passou · RED170/3→GREEN173/0; marcadores vazios individuais/coexistentes aceitos e preservados.
- compatibilidade-login-codex/2 · passou · conteúdo/diretórios/junctions recusados antes de dispatch;135asserções anteriores preservadas.
- compatibilidade-login-codex/3 · passou · prova nativa e home real com locks probe0; gate59arquivos/5931PASS/0FAIL/478s/exit0.
Revisão:1passagem, zero bloqueantes, sem recheck; agente genérico read-only
não garantido pelo harness, sem execução do produto ou acesso a auth real.
Relatório: local: docs/audora/e2e/e2e-compatibilidade-login-codex.md.
CAP atual: local: docs/audora/depuracao/codex-login-locks-capability.json.
Correção concluída sem commit. Login/piloto real continuam separados e pendentes.

## feedback-reprovacao

