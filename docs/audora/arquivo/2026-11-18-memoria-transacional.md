---
id: memoria-transacional
estado: delivered
origem: humano
depende-de: [memoria-proveniente]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/memory-store, templates/memory-transaction-schema.json, skills/memory/references/transacoes.md, tests/memory-store-lib.sh, tests/test-memory-store.sh, tests/test-memory-recovery.sh, tests/test-memory-concurrency.sh, README.md, README.pt-BR.md]
keywords: [transacao, memoria, lock, cas, recovery, rollback]
resumo: Persistir memória por gateway cooperativo com conflito de revisão e recuperação baseada em bytes duráveis.
atualizado-em: 2026-11-18
---

# memoria-transacional

## objetivo

Entregar E4: gateway opt-in com leitores coerentes, CAS e recuperação de
interrupções, preservando revisões não commitadas. Categoria HIGH por dados persistidos.

## criterios-aceite

- **memoria-transacional/1** — QUANDO o modo gerenciado for ativado explicitamente O SISTEMA DEVE exigir ciência de backups brutos versionáveis e manter projetos legados inalterados até essa ativação.
- **memoria-transacional/2** — QUANDO uma revisão for lida O SISTEMA DEVE devolver bytes e revisão de um estado completo sob lock compartilhado, recuperando operação pendente antes da leitura.
- **memoria-transacional/3** — QUANDO dois escritores partirem da mesma revisão O SISTEMA DEVE aceitar no máximo um e devolver conflito ao outro sob lock exclusivo e CAS.
- **memoria-transacional/4** — QUANDO uma alteração de múltiplos arquivos for proposta O SISTEMA DEVE validar a árvore candidata de memória v1 antes de mudar qualquer alvo e representar criação e remoção explicitamente.
- **memoria-transacional/5** — QUANDO houver interrupção após preparação ou durante aplicação O SISTEMA DEVE recuperar um estado completo conhecido usando registros e bytes duráveis, inclusive sem a pasta operacional.
- **memoria-transacional/6** — QUANDO recuperação encontrar bytes diferentes do antes e do depois esperados O SISTEMA DEVE parar sem sobrescrever o drift externo nem apagar backups.
- **memoria-transacional/7** — QUANDO rollback for solicitado O SISTEMA DEVE criar uma nova transação inversa condicionada à revisão atual, sem executar Git ou apagar histórico.
- **memoria-transacional/8** — QUANDO entradas, caminhos ou artefatos estiverem inválidos O SISTEMA DEVE recusar tipos incorretos, aliases, adulteração e limites excedidos sem ler ou escrever fora da superfície autorizada.
- **memoria-transacional/9** — QUANDO o gateway informar garantias O SISTEMA DEVE distinguir cooperação de isolamento obrigatório, proveniência transacional de observação legada e snapshots de bytes de hashes apenas.

## fora-de-escopo

Ativação no workspace, migração automática, sandbox obrigatório, autenticação,
aprovação de publicação compartilhada E5, chamadas pagas e Git mutante.
Fsync de diretório e durabilidade contra falha física de energia não são garantidos.

## decisoes

- 2026-11-17 (humano): aprovou E3/E6 e autorizou continuar E4/E7.
- 2026-11-17 (IA): init exige --acknowledge-raw-backups; blobs contêm bytes originais em texto claro, não dados sanitizados ou cifrados.
- 2026-11-17 (IA): registros/blobs/commits versionáveis em provenance/transactions; .audora guarda apenas lock e staging, reconstruíveis.
- 2026-11-17 (IA): ledger E3 observado permanece independente; modo gerenciado usa este gateway, não observe para silenciar drift.
- 2026-11-17 (IA): plano local: docs/audora/planos/plano-memoria-transacional.md.
- 2026-11-17 (IA): focused Windows41+11+40/0 e POSIX39+11+40/0; race, crash, clone e drift reais em fixtures; nenhum init no workspace.
- 2026-11-17 (IA): read --no-recover é puro, exige lock existente e retorna1 se recovery pendente; consumidores Dream não recuperam indiretamente.
- 2026-11-17 (IA): revisão classe b de /4,/8 comprovou aliases A/a com aplicação parcial; RED41/12, corrigido com unicidade Unicode casefold antes de publicar intents; GREEN53/0 Windows e51/0 POSIX.
- 2026-11-17 (IA): política portátil recusa aliases e rename só de caixa numa transação também em POSIX, sem renomear ou normalizar arquivos automaticamente.

- 2026-11-17 (IA): gate final2987/0,41arquivos,exit0,224s; revisão1+reverificação sem bloqueantes. Resultado humano pendente; modo gerenciado e Dreaming reais não ativados.

- 2026-11-17 (humano): aprovou E4/E7 e autorizou E5: "segue implementando". Sync/arquivamento pós-commit pendentes; Git não autorizado.

## delta

## e2e

- memoria-transacional/1 · passou · opt-in com ciência de raw backups; comandos legados sem marker não criam artefatos.
- memoria-transacional/2 · passou · bytes/revisão sob SH, leitor durante writer EX, expected CAS e modo puro sem criar lock ou recuperar.
- memoria-transacional/3 · passou · dois processos mesma revisão produzem um commit0 e um conflito1; lock permanente, spike kernel real.
- memoria-transacional/4 · passou · schema/seções/estado/órfão/deps/ciclo antes de aplicar, criação/remoção e UTF8/raw CRLF.
- memoria-transacional/5 · passou · crash90 nas fronteiras, primeiro read recupera init e operações, clone sem.audora reconstrói do canônico.
- memoria-transacional/6 · passou · drift após prepared interrompe e mantém alvos, intent e todos os bytes.
- memoria-transacional/7 · passou · inversa restaura bytes em nova revisão sem apagar registros e sem Git.
- memoria-transacional/8 · passou · entradas/caminhos/tipos, backup adulterado e artefato extra recusados; root/request Windows reais.
- memoria-transacional/9 · passou · modo gerenciado cooperativo/proveniência própria explícitos; sem identidade, sandbox ou promessa de energia/fsync diretórios.

relatório: local: docs/audora/e2e/e2e-memoria-transacional.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
