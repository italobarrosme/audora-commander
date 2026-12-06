---
id: release-017-multiharness
estado: delivered
origem: humano
depende-de: [preflight-dreaming-operacao]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, .claude-plugin/plugin.json, .claude-plugin/marketplace.json, .codex-plugin/plugin.json, codex-skills/audora-commander/SKILL.md, RELEASE.md, tests/test-release-017.sh, tests/test-docs.sh, tests/test-corte-sem-uso.sh, tests/test-leitura-por-secao.sh, tests/test-parada-revisao.sh, tests/test-plano-mapa.sh, tests/test-prd-foto.sh, README.md, README.pt-BR.md]
keywords: [release, instalacao, claude, codex]
resumo: Publicar release local limpa 0.17.0 e instalar nas duas CLIs sem dados do workspace.
atualizado-em: 2026-11-19
---

# release-017-multiharness

## objetivo

Criar a versão local 0.17.0 e instalar no Claude Code e no Codex.
Categoria HIGH por alterar instalações pessoais. Pedido explícito autoriza
essa instalação; não autoriza operações Git, inferência ou migração de memória.

## criterios-aceite

- **release-017-multiharness/1** — QUANDO empacotar O SISTEMA DEVE manter versões coerentes em 0.17.0, testar contratos e copiar somente uma lista explícita de produto, sem .audora, credenciais, logs ou memória do workspace.
- **release-017-multiharness/2** — QUANDO instalar no Claude Code O SISTEMA DEVE usar marketplace limpo, verificar registro e hashes e preservar cache anterior; desativar a edição anterior somente depois da confirmação da nova.
- **release-017-multiharness/3** — QUANDO instalar no Codex O SISTEMA DEVE usar plugin nativo com entrada sob demanda e hooks vazios explícitos, verificar registro e arquivos, preservar skills pessoais e informar limites de integração.
- **release-017-multiharness/4** — QUANDO concluir O SISTEMA DEVE registrar testes e revisão independente, manter store/política/E9 desligados e não fazer commit/tag/push nem chamar modelos.

## fora-de-escopo

Marketplace público, Git mutante, port completo de hooks Codex, equivalência
de permissões, validação comportamental por inferência, conversas adicionais,
ativação de store/política/E9 ou alteração de skills pessoais existentes.

## decisoes

- 2026-11-19 (humano): "cria a versão nova e instale no claudecode e no codex".
- 2026-11-19 (IA): marketplace separado audora-commander-releases com pacote
  limpo; manter o marketplace de desenvolvimento e o cache anterior.
- 2026-11-19 (IA): Codex procedures-only lê canônico sob demanda, sem alterar
  orçamento do contexto original; arquivos extras conferidos por manifesto
  integral da release, pois o doctor original não os inventaria.

## e2e

/1: contratos RED12PASS/17FAIL→GREEN29/0; sete alvos independentes494/0.
Pacote99arquivos,102entradas no manifesto e103 contando o próprio manifesto;
revisão única0bloqueantes, hashes/ausência de extras e links conferidos.
/2: Claude0.17.0 enabled,99hashes da raiz efetiva conferidos,9skills/2agentes;
entrada dev anterior desativada após confirmação, sem remover cadastro/origem.
/3: Codex0.17.0 enabled,99hashes do cache conferidos; app-server novo reconhece
audora-commander:audora-commander,0erros/0chamadas de modelo; skill pessoal intacta.
/4: suíte61arquivos/6414PASS/0FAIL/exit0,782s. Sistema ativo temporário liberado.
Guards anteriores6execuções exit0; checagem final registrada no relatório local.
Sem Git mutante, ativação store/política/E9 ou leitura de outras conversas.
Limites: Codex procedures-only, sem hooks automáticos; dispatch Claude não
exercitado por inferência; LICENSE ausente na fonte e no pacote local.
Fonte permanece sem commit; release local não equivale a publicação pública.
Relatório: local: docs/audora/e2e/e2e-release-017-multiharness.md.

## feedback-reprovacao
