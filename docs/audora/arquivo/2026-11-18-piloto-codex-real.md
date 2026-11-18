---
id: piloto-codex-real
estado: delivered
origem: humano
depende-de: [dreaming-codex, piloto-dreaming]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md]
keywords: [piloto, codex, conversa, cobertura, selecao]
resumo: Preparar o piloto Codex com somente a conversa selecionada e demonstrar sua cobertura real.
atualizado-em: 2026-11-18
---

# piloto-codex-real

## objetivo

Preparar o piloto Codex com a conversa deste projeto explicitamente selecionada,
demonstrando limites de cobertura antes de qualquer inferência. Categoria HIGH:
execução futura envolve dados e custo, mas este preparo é exclusivamente local.

## criterios-aceite

- **piloto-codex-real/1** — QUANDO selecionar os dados O SISTEMA DEVE conferir o identificador da conversa e o projeto sem coletar outras conversas ou credenciais.
- **piloto-codex-real/2** — QUANDO a fonte ativa exceder o limite de ingestão O SISTEMA DEVE preservar um recorte estável de linhas completas com mapa e hashes, declarando a cobertura parcial sem inventar raízes.
- **piloto-codex-real/3** — QUANDO normalizar o recorte O SISTEMA DEVE apresentar contagens, lacunas e eventos elegíveis obtidos do normalizador real, sem transformar hashes em aprendizados semânticos.
- **piloto-codex-real/4** — QUANDO preparar o plano O SISTEMA DEVE vincular corpus, alvo e limites propostos, distinguindo modelo reportado de modelo validado e mantendo execução não autorizada.
- **piloto-codex-real/5** — QUANDO os dados forem insuficientes O SISTEMA DEVE explicar os bloqueios e o próximo passo sem executar modelo, ativar store, publicar ou agendar.

## fora-de-escopo

Inferência real e autenticação; leitura de configuração pessoal; outras conversas;
instalação; alteração dos contratos E6/E7; promoção de memória; Git mutante;
ativação E9. Este preparo não representa piloto real concluído.

## decisoes

- 2026-11-18 (humano): "vamo seguir entao" — continuar para preparação do piloto.
- 2026-11-18 (humano): "Somente esta conversa sobre o Audora" — seleção dos dados.
- 2026-11-18 (humano): "continua ate finalizar" — concluir o preparo local e registrar seus limites.
- Localização limitada aos nomes que correspondem ao ID da sessão corrente,
  nos dias desta conversa; nenhum índice geral ou outra conversa foi lido.
- Fonte nativa excede16MiB e está ativa; usar recorte com proveniência explícita.
- Uma conversa não demonstra duas raízes independentes; subagentes não mudam isso.
- Modelo encontrado em turn_context pode compor somente uma proposta de plano;
  sua presença no log não comprova disponibilidade, preço ou resolução pelo CLI.

## e2e

- piloto-codex-real/1 · passou · ID/cwd conferidos; somente esta conversa.
- piloto-codex-real/2 · passou · snapshot416linhas/2134535bytes com mapa/hash e prefixo estável em duas leituras.
- piloto-codex-real/3 · passou · E6 real exit0:44calls/108usage/0roots/0anomalias.
- piloto-codex-real/4 · passou · plano v2 exit0:0elegíveis/44excluídos; execução não autorizada.
- piloto-codex-real/5 · passou · 13invariantes locais; nenhum modelo, ativação ou publicação.
Relatório: local: docs/audora/e2e/e2e-piloto-codex-real.md.
Preparo local finalizado; piloto de modelo não executado. Sync pós-commit pendente.
A revisão semântica local foi aprovada e implementada no nó revisao-conversa-local,
com gate55arquivos/4359PASS/0FAIL, sem flexibilizar E6/E7 ou afirmar recorrência.
Entrega finalizada pela diretriz humana; operação com modelo continua pendente.

## fechamento

2026-11-18: implementação consolidada no commit 57f60c6, por pedido explícito de commit.
Arquivos filtrados pelo escopo do lote; arquivos compartilhados não indicam autoria exclusiva.
Critérios e ressalvas preservados; sync de memória e foto do projeto neste fechamento.
