---
id: ativacao-memoria-transacional
estado: discarded
origem: humano
depende-de: [memoria-transacional, evolucao-contexto-memoria]
arquivos: [MEMORY.md]
keywords: [memoria, ativacao, transacao, backup, cas]
resumo: Preparar e ativar o gateway transacional neste workspace somente após revisar os backups brutos e autorizar seu efeito.
atualizado-em: 2026-11-19
---

# ativacao-memoria-transacional

## objetivo

Preparar inventário exato e ativação E4 revisável para a memória do próprio
Audora. HIGH: cria persistência adicional e muda o fluxo das escritas futuras.

## criterios-aceite

- **ativacao-memoria-transacional/1** — QUANDO preparar a ativação O SISTEMA DEVE listar paths, tamanhos e hashes do inventário canônico, estimar blobs distintos, verificar limites e ausência de store, sem criar backups ou executar init.
- **ativacao-memoria-transacional/2** — QUANDO solicitar autorização O SISTEMA DEVE apresentar comando, destinos, dados brutos em texto claro inclusive não commitados, efeitos nas futuras escritas e ausência de deinit, sem atribuir aceite ao pedido genérico de continuação.
- **ativacao-memoria-transacional/3** — QUANDO o humano autorizar O SISTEMA DEVE reconferir o inventário e runtimes, executar init uma vez na janela sem escritores e comparar a revisão com a previsão, preservando bytes canônicos e sem instalar, publicar memória ou executar Git.
- **ativacao-memoria-transacional/4** — QUANDO a ativação terminar O SISTEMA DEVE verificar read --no-recover, conflito de revisão e consultas gerenciadas sem recovery, registrar resultados e usar transação para fechar nó e índice, mantendo E9 e política E5 desativados.

## fora-de-escopo

Init antes de autorização específica; política E5; sandbox/enforcement;
aprendizado/aprovação de piloto; outras conversas; chamadas a modelos;
agendamento; commit/push/merge; instalar ou mudar configuração pessoal;
deinit manual, apagar lock/blobs ou prometer rollback do init.

## decisoes

- 2026-11-19 (humano): "Manter o modo atual"; ativação não adotada neste
  workspace. Não executar init ou criar backups brutos com esta proposta.
  Qualquer ativação futura exige novo pedido explícito e prévia atualizada.
- 2026-11-19 (humano): "segue" após validação da memória e informação de que
  o store ainda está desativado; autoriza preparar o próximo passo.
- 2026-11-19 (IA): obter confirmação do efeito concreto antes de passar a
  flag acknowledge-raw-backups; não presumir consentimento aos backups.
- 2026-11-19 (IA): inventário inclui arquivos dirty/untracked; preview contém
  metadados, não cópias dos conteúdos. Fontes de conversa/auth não entram.
- 2026-11-19 (IA): init não recebe hash esperado; pré-checagem não equivale
  a CAS do inventário, e o lock não impede escritor externo. Drift exige parar.
- 2026-11-19 (IA): init não tem deinit/rollback próprio; backups recuperam
  memória gerenciada, mas não tornam a ativação automaticamente reversível.

## e2e

Preparação /1–/2 conferida:82arquivos/444708bytes, hashes e limites válidos,
rechecagem restrita8/0. Aplicação /3–/4 não executada por escolha humana;
store, lock e backups não criados. Demanda encerrada como opção não adotada.
Prévia local: docs/audora/e2e/ativacao-memoria-transacional-previa.md.

## feedback-reprovacao

O humano selecionou "Manter o modo atual" na revisão da prévia.
