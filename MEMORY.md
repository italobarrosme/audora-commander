memory-schema: 1

# MEMORY — audora-commander

> Memória do produto: o que ele faz, regras inegociáveis, o que aprendemos e
> o estado de cada demanda. Requisito não escrito aqui é requisito que não
> existe. Este arquivo é o ÍNDICE MESTRE; o corpo de cada nó vive em
> `docs/audora/memory/<id>.md` (1 nó = 1 arquivo, ver
> templates/no-template.md).

## Propósito [carga: sempre]

Plugin de Claude Code que implementa um framework de desenvolvimento assistido
por IA com 5 princípios: MEMORY vivo, planejamento just-in-time, separação O-Quê/Como, processo
proporcional ao risco, e IA executa / humano decide. Público: dev solo ou
time pequeno em projetos web/mobile/api.

## Constituição [carga: sempre]

- **stack**: Markdown (skills, templates, docs) + JSON (manifests, hooks) +
  bash (hooks, suíte `tests/`) + Node.js sem pacotes externos no adaptador Codex.
- **restricoes**: cada SKILL.md e cada arquivo de `skills/*/references/`
  ≤ 250 linhas; conteúdo em português (exceções
  aprovadas: 2026-08-24 README.md principal em inglês, com README.pt-BR.md
  linkado; 2026-08-25 nomes de skills, categorias de risco e enum de estado
  em inglês — identificadores EN, prosa PT); schemas vivem só em
  `templates/`; hook injeta ponteiro curto, nunca o framework inteiro;
  Windows suportado via wrapper polyglot `.cmd`; código executável só em
  `hooks/` e `tests/` (suíte bash).
- **padroes**: toda skill tem frontmatter `name`+`description` ("Use
  quando..."), Lei de Ferro em bloco de código no topo, "Anuncie ao começar",
  fluxo numerado, tabela de red flags e seção "PRÓXIMA SKILL"; skill de FASE
  tem também `## Bloco de fechamento` apontando
  `templates/bloco-fechamento-template.md` (skill-ferramenta não tem).
- **como-rodar**: `bash tests/run.sh` (suíte do plugin, em paralelo; exit 1
  se algo falha; `SUITE_JOBS=1` = em série). Validação de instalação = `claude plugin uninstall
  audora-commander@audora-commander-dev && ./install.sh` seguido do
  checklist do README.md em sessão interativa. Rodar
  evals de comportamento: `bash tests/evals.sh` (manual, custa; fora do `run.sh`).
- **ferramenta-e2e**: `claude -p` (projeto não-web, sem docker) — sessão
  real do Claude Code com o plugin instalado do cache.
- **gate**: `bash hooks/gate <id-da-demanda>` — suíte + anti-fraude de teste;
  lint/typecheck ausentes na stack, pulados com aviso.

## Aprendizados [carga: sempre]

Aprendizados vivem em `docs/audora/aprendizados.md` (1 linha cada, consulta seletiva — skill memory, carregar-contexto).

## Índice de nós [carga: sempre]

- docs-permissoes | delivered | Docs de permissões → docs/audora/arquivo/2026-09-04-docs-permissoes.md
- gate-mecanico | delivered | Gate mecânico → docs/audora/arquivo/2026-09-04-gate-mecanico.md
- autopilot | delivered | Autopilot → docs/audora/arquivo/2026-09-05-autopilot.md
- loop-motor | delivered | Motor de loop → docs/audora/arquivo/2026-09-05-loop-motor.md
- limpeza-codigo-morto | delivered | Limpeza de código morto → docs/audora/arquivo/2026-09-27-limpeza-codigo-morto.md
- otimizacao-tokens | delivered | Otimização de tokens → docs/audora/arquivo/2026-09-28-otimizacao-tokens.md
- readme-skills | delivered | README por skill → docs/audora/arquivo/2026-09-28-readme-skills.md
- plugin-v0.1.0 | delivered | Plugin v0.1.0 → docs/audora/arquivo/2026-09-27-plugin-v0.1.0.md
- resumo-de-fase | delivered | Resumo de fase → docs/audora/arquivo/2026-08-31-resumo-de-fase.md
- memory-fatiada | delivered | Memory fatiada → docs/audora/arquivo/2026-08-31-memory-fatiada.md
- skill-worktree | delivered | Skill worktree → docs/audora/arquivo/2026-08-27-skill-worktree.md
- comandos-ingles | delivered | Comandos em inglês → docs/audora/arquivo/2026-08-25-comandos-ingles.md
- grafo-v2 | delivered | GRAFO v2 → docs/audora/arquivo/2026-08-25-grafo-v2.md
- validate-estado-no | delivered | Estado validado no nó → docs/audora/arquivo/2026-09-28-validate-estado-no.md
- contexto-por-fase | delivered | Contexto zerado por fase → docs/audora/arquivo/2026-09-29-contexto-por-fase.md
- corte-sem-uso | delivered | Corte do sem uso → docs/audora/arquivo/2026-09-30-corte-sem-uso.md
- plano-mapa | delivered | Plano-mapa + localização → docs/audora/arquivo/2026-10-01-plano-mapa.md
- prd-foto | delivered | PRD-foto → docs/audora/arquivo/2026-10-01-prd-foto.md
- parada-revisao | delivered | Parada da revisão → docs/audora/arquivo/2026-10-01-parada-revisao.md
- leitura-por-secao | delivered | Leitura por seção → docs/audora/arquivo/2026-10-02-leitura-por-secao.md
- skill-cleanup | delivered | Skill de limpeza → docs/audora/arquivo/2026-10-02-skill-cleanup.md
- cleanup-alvo-ausente | delivered | Alvo ausente só se existiu → docs/audora/arquivo/2026-10-03-cleanup-alvo-ausente.md
- cleanup-lote-encadeado | delivered | Lote encadeado da cleanup → docs/audora/arquivo/2026-10-03-cleanup-lote-encadeado.md
- cleanup-link-preciso | delivered | Link preciso da cleanup → docs/audora/arquivo/2026-10-03-cleanup-link-preciso.md
- suite-paralela | delivered | Suíte em paralelo → docs/audora/arquivo/2026-10-05-suite-paralela.md
- cleanup-commit-curto | delivered | Commit curto da cleanup → docs/audora/arquivo/2026-10-07-cleanup-commit-curto.md
- memoria-integra | delivered | Memória íntegra → docs/audora/arquivo/2026-10-09-memoria-integra.md
- caminhos-sem-saida | planned | Caminhos sem saída | HOTFIX com regra única de registro; debug avulso passa pela porta; rota para pedido sem mudança; e2e volta após fix; retomada do sync pós-merge | roteamento, hotfix, debug, e2e, sync, porta | skills/audora-commander/SKILL.md, skills/debug/SKILL.md, skills/e2e/SKILL.md, skills/validate/
- contratos-de-texto | planned | Contratos de texto | Seção "Decisões tomadas pela IA" no template e destino em LIGHT; localização da execute sem mapa; PARADA clara no plan; cosméticos de numeração e skill-ferramenta | template, plano, execute, plan, decisoes | templates/plano-template.md, skills/execute/SKILL.md, skills/plan/SKILL.md, skills/memory/SKILL.md, templates/bloco-fechamento-template.md
- faxina-restos | delivered | Faxina do sem uso → docs/audora/arquivo/2026-10-08-faxina-restos.md
- memory-inicio-fim | planned | Memória no início e fim | Memória escrita/atualizada no início e no fim de toda demanda | memory, ciclo, enforcement | skills/
- scope-batch | delivered | Scope em lote → docs/audora/arquivo/2026-09-01-scope-batch.md
- sync-mecanizado | delivered | Sync mecanizado → docs/audora/arquivo/2026-09-04-sync-mecanizado.md
- light-enxuto | delivered | LIGHT enxuto → docs/audora/arquivo/2026-09-01-light-enxuto.md
- decisoes-vivas-poda | delivered | Poda das decisões vivas → docs/audora/arquivo/2026-09-01-decisoes-vivas-poda.md
- decisoes-vivas-auditoria | discarded | Auditoria das decisões vivas → docs/audora/arquivo/2026-09-28-decisoes-vivas-auditoria.md (descartado pelo humano em 2026-09-28, antes do scope)
- skill-memory | discarded | Skill MEMORY | Absorvido pela skill memory em 2026-08-26 (memory = memória do produto + aprendizados) | memoria, aprendizado, skill | —
- skill-poc | planned | Skill POC | ≥3 POCs por demanda exploratória, usuário escolhe 1 para desenvolver | poc, estudo, prototipo | skills/
- porte-multi-harness | planned | Porte multi-harness | Porte para outros harnesses (Codex, Cursor) | porte, harness | —
- marketplace-publico | planned | Marketplace público | Publicação em marketplace público | marketplace, publicacao | —
- agentes-dedicados | delivered | Agentes dedicados → docs/audora/arquivo/2026-10-15-agentes-dedicados.md
- docs-bilingues | delivered | README bilíngue → docs/audora/arquivo/2026-08-24-legado-GRAFO-ARQUIVO.md
- e2e-playwright-docker | delivered | e2e Playwright + compose → docs/audora/arquivo/2026-08-24-legado-GRAFO-ARQUIVO.md
- skill-depurar | delivered | Skill de debug → docs/audora/arquivo/2026-08-24-legado-GRAFO-ARQUIVO.md
- evals-comportamento | delivered | Evals de comportamento → docs/audora/arquivo/2026-10-11-evals-comportamento.md
- porta-anuncio | delivered | Anúncio da porta obrigatório → docs/audora/arquivo/2026-10-13-porta-anuncio.md
- retomada-execute | planned | Retomada por comando | O eval tdd mostrou o plugin ignorando "execute de <id>" em ~1/3 dos runs (2026-10-10): sem skill, pergunta o que fazer; a porta deve reconhecer "<fase> de <id>" sempre. | retomada, execute, porta, session-start, eval | skills/audora-commander/SKILL.md, hooks/session-start
- cerimonia-enxuta | planned | Cerimônia enxuta | Encolher o processo: LIGHT sem nó, bloco de fechamento curto, guardas com folga. | light, cerimonia, plano, e2e, cleanup, bloco-fechamento, carga, guardas | skills/audora-commander/SKILL.md, skills/validate/, skills/cleanup/SKILL.md, hooks/cleanup, templates/bloco-fechamento-template.md, tests/test-carga.sh
- gate-anti-edicao | planned | Gate anti-edição | Gate compara contra a base da demanda, reprova assert editado e exige suíte completa; bug lista comportamento inalterado. | gate, anti-fraude, assert, base, suite-completa, regressao, hotfix | hooks/gate, templates/gate-template.md, skills/execute/SKILL.md
- status-retomada | planned | Status e retomada | Ver o que está em aberto e retomar sem lembrar o comando; versão sobe a cada entrega com nota de migração. | status, retomada, session-start, versao, release, migracao, brownfield | hooks/session-start, skills/audora-commander/SKILL.md, .claude-plugin/
- aprendizados-escopo | planned | Aprendizados com escopo | Aprendizado com escopo de arquivo, varredura de obsoleto e promoção do reincidente a hook ou Constituição. | aprendizados, escopo, obsoleto, invalidacao, promocao, erro-repetido | skills/memory/SKILL.md, templates/aprendizados-template.md, hooks/cleanup
- relatorio-entrega | delivered | Relatório de entrega → docs/audora/arquivo/2026-10-15-relatorio-entrega.md
- entrega-clara | delivered | Entrega clara no chat → docs/audora/arquivo/2026-10-23-entrega-clara.md
- gitignore-padrao | delivered | .gitignore padrão → docs/audora/arquivo/2026-10-26-gitignore-padrao.md
- review-avulsa | planned | Review avulsa | Skill de review chamável fora do fluxo (pedir e receber review), que usa o revisor e lê os critérios do nó quando há MEMORY. | review, code-review, revisor, avulsa, criterios, disciplina | skills/, agents/revisor.md

- evolucao-contexto-memoria | planned | Contexto, memória e Dreaming | Evoluir contexto, distribuição e memória até Dreaming avaliado, por entregas independentes. | contexto, memoria, dreaming, concorrencia, distribuicao, auditoria | hooks/, skills/memory/, templates/, tests/
- baseline-verificavel | delivered | Baseline verificável | Estabelecer execução reproduzível da suíte e isolamento verificável antes da evolução da memória. | baseline, testes, windows, bash, isolamento, assercoes | tests/run.sh, tests/lib.sh, tests/evals.sh, tests/evals-lib.sh
- distribuicao-verificavel | delivered | Distribuição verificável | Verificar conteúdo distribuído, capacidades declaradas e resultado dos instaladores sem alterar configurações pessoais. | doctor, distribuicao, manifest, integridade, instalacao, capabilities | hooks/doctor, install.sh, install.cmd, hooks/session-start, templates/, tests/
- consulta-contexto | delivered | Consulta de contexto | Consultar memória v1 com termos literais, limites explícitos e recorte ativo, sem migrar os arquivos. | consulta, contexto, memoria, progressive-disclosure, stale, literal | hooks/memory-query, skills/memory/, templates/, tests/

- memoria-proveniente | delivered | Memória proveniente | Registrar observações verificáveis de alterações da memória sem inventar autoria nem publicar conteúdo sensível. | provenance, memoria, hashes, autoria, drift, auditoria | hooks/memory-provenance, templates/memory-event-schema.json, skills/memory/references/proveniencia.md
- telemetria-local | delivered | Telemetria local | Normalizar logs selecionados em corpus local de metadados sanitizados por projeto. | telemetria, traces, replay, privacidade, corpus, dreaming | hooks/trace-normalize, templates/trace-policy.json, tests/test-trace-normalize.sh

- memoria-transacional | delivered | Memória transacional | Persistir memória por gateway cooperativo com conflito de revisão e recuperação baseada em bytes duráveis. | transacao, memoria, lock, cas, recovery, rollback | hooks/memory-store, templates/memory-transaction-schema.json, tests/test-memory-concurrency.sh
- dreaming-propostas | delivered | Dreaming de propostas | Gerar propostas revisáveis com evidências de corpus selecionado sem publicar memória. | dreaming, propostas, corpus, curadoria, evidencias, orçamento | hooks/dream, agents/curador.md, templates/dream-policy.json, tests/test-dream-orchestrator.sh

- memoria-permissionada | delivered | Memória com permissões | Aplicar permissões cooperativas e aprovação vinculada à revisão e ao conteúdo sem inventar identidade ou isolamento. | policy, permissoes, memoria, aprovacao, escopo, cleanup | hooks/memory-store, hooks/cleanup-managed, templates/memory-policy.json, agents/revisor.md
- dreaming-avaliado | delivered | Dreaming avaliado | Comparar decisões de memória antes e depois de uma proposta sem publicar automaticamente. | dreaming, evals, holdout, qualificacao, publicacao | tests/dream-evals.sh, hooks/memory-store, templates/dream-evaluation-profile.json
- piloto-dreaming | delivered | Preparação do piloto | Preparar um piloto manual revisável sem executar modelos ou ativar operação contínua. | dreaming, piloto, preparo, custo, inspecao | hooks/dream, templates/dream-pilot-plan-schema.json, tests/test-dream-pilot.sh
- dreaming-codex | delivered | Dreaming com Codex | Adaptar Dreaming ao Codex com protocolo próprio e preservação do fluxo Claude. | codex, dreaming, executor, protocolo, isolamento | hooks/dream, hooks/dream-codex, hooks/dream-codex.mjs, tests/dream-evals-codex.sh
- piloto-codex-real | delivered | Preparo do piloto Codex | Preparar o piloto Codex com somente a conversa selecionada e demonstrar sua cobertura real. | piloto, codex, conversa, cobertura, selecao | hooks/trace-normalize, hooks/dream, docs/audora/memory/piloto-codex-real.md
- revisao-conversa-local | delivered | Revisão local de conversa | Preparar evidência textual local de uma conversa para revisão humana sem inferência ou publicação. | revisao, conversa, trechos, previa, evidencia | hooks/session-review, templates/session-review-selection-schema.json, tests/test-session-review.sh

<!-- Regras de manutenção: ver templates/MEMORY-template.md (skill memory).
     Nós entregues até 2026-08-24 vivem no legado
     docs/audora/arquivo/2026-08-24-legado-GRAFO-ARQUIVO.md (conteúdo
     intocado); entregas novas vão para docs/audora/arquivo/AAAA-MM-DD-<id>.md. -->
