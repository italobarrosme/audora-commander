---
id: consulta-contexto
estado: delivered
origem: humano
depende-de: [baseline-verificavel]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/memory-query, skills/memory/SKILL.md, skills/memory/references/consultar.md, templates/aprendizados-template.md, templates/decisoes-vivas-template.md, tests/test-memory-query.sh, tests/test-leitura-por-secao.sh, README.md, README.pt-BR.md]
keywords: [consulta, contexto, memoria, progressive-disclosure, stale, literal]
resumo: Consultar memória v1 com termos literais, limites explícitos e recorte ativo, sem migrar os arquivos.
atualizado-em: 2026-11-18
---

# consulta-contexto

## objetivo

Entregar E2 do roadmap: consulta de aprendizados, decisões e índice ativo por
API local limitada, preservando a memória v1 e dependências históricas.
Categoria MEDIUM: leitor novo sem migração ou efeito externo.

## criterios-aceite

- **consulta-contexto/1** — QUANDO aprendizados ou decisões forem buscados O SISTEMA DEVE tratar termos como texto literal e excluir registros invalidados de todas as fontes consultadas.
- **consulta-contexto/2** — QUANDO fase e termos forem informados O SISTEMA DEVE selecionar aprendizados pela fase exata OU pelos termos, incluindo a fonte legada do MEMORY.
- **consulta-contexto/3** — QUANDO a consulta exceder limites O SISTEMA DEVE limitar hits e texto, sinalizar truncamento e informar fonte e linha; consulta vazia deve retornar coleção vazia válida.
- **consulta-contexto/4** — QUANDO o índice for consultado O SISTEMA DEVE retornar recorte ativo ou o nó solicitado com dependências de um salto, incluindo metadata de delivered sem ler corpos arquivados.
- **consulta-contexto/5** — QUANDO houver falha de leitura ou caminho inseguro O SISTEMA DEVE informar erro sem escrever memória, executar termos ou ler fora da raiz autorizada.
- **consulta-contexto/6** — QUANDO contexto for carregado pelas skills O SISTEMA DEVE usar consulta limitada, preservar compatibilidade v1 e medir bytes sem alegar tokens ou ganhos de modelo não medidos.
- **consulta-contexto/7** — QUANDO o auxiliar não estiver instalado O SISTEMA DEVE informar degradação e manter fallback limitado que exclua invalidados sem avaliar termos como código.

## fora-de-escopo

Mover índice/histórico, mudar formato de aprendizados, embeddings, alterar
CLAUDE.md global, varrer outros projetos, eval pago ou afirmar melhoria de
qualidade/custo de modelo sem medição. Curadoria LLM fica para E7/E8.

## decisoes

- 2026-11-16 (humano): aprovou E0 e autorizou avançar para E1/E2.
- 2026-11-16 (IA): search/index produzem JSON; limite default 20, máximo 200, texto até 2048 caracteres por hit e saída até 64 KiB; limites explícitos e truncamento sinalizado.
- 2026-11-16 (IA): erro de uso 2, leitura/UTF-8/path inseguro 3; coleção vazia 0; missing_dependencies explícito sem inventar metadata.
- 2026-11-16 (IA): manter dados v1 no lugar; helper é somente leitura. Não elevar tetos/pinos de carga para absorver o novo fluxo.
- 2026-11-16 (IA): plano local: docs/audora/planos/plano-consulta-contexto.md.
- 2026-11-16 (IA): index --term descobre IDs ativos por metadata literal; exclusivo com --id. Dependências ausentes têm contador total e corte explícito, sem cortar IDs.
- 2026-11-16 (IA): implementação pronta, query75/0 e gate conjunto2623/0. Fallback verificado como contrato estático; aderência de agente real não foi medida e fica explícita no roteiro humano.

- 2026-11-17 (humano): aprovou E1/E2 e autorizou E3/E6: "pode continuar implementando". Sync/arquivamento pós-commit pendentes; nenhum Git mutante autorizado.

## delta

## e2e

- consulta-contexto/1 · passou · literal/invalidados em ambas as fontes, query real sem ressuscitar decisões.
- consulta-contexto/2 · passou · fase OU termos, legacy/arquivo, CRLF e missing opcionais.
- consulta-contexto/3 · passou · hits/textos/metadata limitados em JSON64KiB, com contador e flags explícitos.
- consulta-contexto/4 · passou · metadata ativa, --term, --id e deps1salto delivered sem abrir archive.
- consulta-contexto/5 · passou · unsafe/UTF-8/ENOTDIR/runtime são erros, sem escrita.
- consulta-contexto/6 · passou · carga57735/66925 sem subir tetos; fixture7577B→335B, sem alegação de tokens.
- consulta-contexto/7 · passou · contrato normativo aprovado pelo humano em 2026-11-17; guards verificados, sem eval de agente real nesta entrega.
relatório: local: docs/audora/e2e/e2e-consulta-contexto.md

## feedback-reprovacao

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
