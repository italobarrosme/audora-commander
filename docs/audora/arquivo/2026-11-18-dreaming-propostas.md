---
id: dreaming-propostas
estado: delivered
origem: humano
depende-de: [memoria-proveniente, telemetria-local]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream, hooks/dream-executor, agents/curador.md, templates/dream-run-schema.json, templates/dream-finding-schema.json, templates/dream-proposal-schema.json, templates/dream-policy.json, skills/memory/references/dreaming.md, tests/test-dream-orchestrator.sh, README.md, README.pt-BR.md]
keywords: [dreaming, propostas, corpus, curadoria, evidencias, orçamento]
resumo: Gerar propostas revisáveis com evidências de corpus selecionado sem publicar memória.
atualizado-em: 2026-11-18
---

# dreaming-propostas

## objetivo

Entregar E7: ciclo manual de curadores limitados e revisor independente que
produz propostas com diff, revisão base e evidência rastreável. Categoria HIGH.

## criterios-aceite

- **dreaming-propostas/1** — QUANDO um lote for solicitado O SISTEMA DEVE capturar somente memória e corpus selecionados, verificar tipos e caminhos e escrever apenas artefatos operacionais sob .audora/dream.
- **dreaming-propostas/2** — QUANDO curadores e revisor forem executados O SISTEMA DEVE fornecer dados como conteúdo não confiável, usar papéis separados e impedir que corpus ou resposta escolham comandos ou ferramentas.
- **dreaming-propostas/3** — QUANDO uma proposta citar evidência O SISTEMA DEVE resolver IDs elegíveis, excluir eventos anômalos ou sem raiz conhecida e calcular prevalência e contraexemplos por sessões raiz distintas.
- **dreaming-propostas/4** — QUANDO uma proposta for produzida O SISTEMA DEVE apresentar revisão base, digests, texto antes/depois, diff e parecer independente sem alterar memória, Git ou configurações.
- **dreaming-propostas/5** — QUANDO orçamento ou prazo forem atingidos O SISTEMA DEVE encerrar parcial, preservar resultados concluídos e não iniciar chamadas além do limite explícito.
- **dreaming-propostas/6** — QUANDO o mesmo lote for repetido O SISTEMA DEVE reutilizar o estado persistido sem nova chamada; nova autorização deve ser explícita e não alterar o marcador de ingestão.
- **dreaming-propostas/7** — QUANDO houver interrupção após possível dispatch O SISTEMA DEVE declarar unknown-outcome e não repetir automaticamente chamadas de resultado desconhecido.
- **dreaming-propostas/8** — QUANDO o executor real não estiver disponível ou autorizado O SISTEMA DEVE recusar chamadas pagas e manter modo offline explícito sem fallback para modelo real.

## fora-de-escopo

Publicação, avaliação E8, agendamento E9, logs reais nesta entrega, chamadas
pagas, autenticação de histórico e inferência causal a partir de hashes.

## decisoes

- 2026-11-17 (humano): autorizou implementar E4/E7 após aprovar E3/E6.
- 2026-11-17 (IA): executor fixo Claude bare/tool-free; CLI não instalado no ambiente, sem instalação implícita; contrato testado offline.
- 2026-11-17 (IA): corpus E6 contém somente metadados; propostas são observacionais não verificadas, nunca prova de causa ou instrução publicável.
- 2026-11-17 (IA): run é endereçado por entradas, prompts, política e executor; nova chamada requer nonce novo explícito.
- 2026-11-17 (IA): implementação congelada64/0 Windows e63/0 POSIX; CLI real indisponível, somente contratos offline provados. Alias sonnet não resolvido/versionado; qualidade e cobrança reais não avaliadas.
- 2026-11-17 (IA): managed read --no-recover impede recuperação/publicação por efeito de Dreaming; marcador/lock ausentes exigem intervenção explícita.

- 2026-11-17 (IA): gate final2987/0,41arquivos,exit0,224s; revisão1+reverificação sem bloqueantes. Resultado humano pendente; modo gerenciado e Dreaming reais não ativados.

- 2026-11-17 (humano): aprovou E4/E7 e autorizou E5: "segue implementando". Sync/arquivamento pós-commit pendentes; Git não autorizado.

## delta

## e2e

- dreaming-propostas/1 · passou · corpus E6 real sintético, tipos/projeto/lineage/caminhos, paths Windows e memória intacta.
- dreaming-propostas/2 · passou · papéis separados, dados untrusted e adapter tools vazio/strictMCP com CLI falsa; aderência de modelo real não medida.
- dreaming-propostas/3 · passou · IDs fonte/linha resolvidos, raízes únicas, contraexemplos dedup e consolidação entre dois shards.
- dreaming-propostas/4 · passou · base/digests/before/after/diff/parecer, candidatos não publicados e conflitos explícitos.
- dreaming-propostas/5 · passou · max-calls1 sem reviewer parcial, timeout offline e processo falso com filho terminado por GNUtimeout.
- dreaming-propostas/6 · passou · ID estável/replay sem novas chamadas, nonce novo e rejeição de artifacts adulterados.
- dreaming-propostas/7 · passou · SIGKILL após inflight e run.json ausente com artifacts preservados bloqueiam redispatch, unknown-outcome explícito.
- dreaming-propostas/8 · passou · sem autorização/CLI recusa; contratos com stub offline e sem fallback para modelo real.

relatório: local: docs/audora/e2e/e2e-dreaming-propostas.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
