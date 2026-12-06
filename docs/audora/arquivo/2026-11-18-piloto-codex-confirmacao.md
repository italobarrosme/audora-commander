---
id: piloto-codex-confirmacao
estado: delivered
origem: humano
depende-de: [piloto-conversa-executado, perfil-codex-sem-avisos, runtime-home-codex]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md]
keywords: [piloto, codex, confirmacao, validacao]
resumo: Confirmar o perfil corrigido com uma execução adicional limitada e preservar o diagnóstico da primeira tentativa.
atualizado-em: 2026-11-18
---

# piloto-codex-confirmacao

## objetivo

Concluir a validação real após eliminar os avisos de configuração, mantendo
a primeira tentativa inválida intacta. Operação HIGH do mesmo piloto autorizado.

## criterios-aceite

- **piloto-codex-confirmacao/1** — QUANDO preparar a confirmação O SISTEMA DEVE verificar login e CAP atual, preservar o run anterior e reutilizar exatamente os três trechos e91bytes selecionados, sem consultar outros históricos.
- **piloto-codex-confirmacao/2** — QUANDO executar O SISTEMA DEVE realizar no máximo uma tentativa CLI adicional com gpt-6.1-sol e120segundos, limitando o total a duas, com novo baseline/recibo e sem retry ou troca de modelo.
- **piloto-codex-confirmacao/3** — QUANDO receber o resultado O SISTEMA DEVE verificar transporte, hashes, limites e citações, aceitar resultado vazio e manter desconhecidos custo e modelo efetivo, sem afirmar sucesso quando houver recusa.
- **piloto-codex-confirmacao/4** — QUANDO concluir a operação O SISTEMA DEVE conferir preservação das entradas e memória, avaliar novidade com limites de sessão única e exigir revisão humana antes de qualquer aplicação, sem publicar, agendar ou alterar Git.

## fora-de-escopo

Terceira tentativa, novas seleções, outras conversas, mudança de código,
auth pessoal, publicação, ativação de memória/store, E9 e commit/push.

## decisoes

- 2026-11-18 (humano): diretriz persistente "continua ate finalizar" e
  autenticação concluída com "pronto" no piloto em andamento.
- 2026-11-18 (IA): o limite1 foi definido pelo agente para a primeira operação,
  não foi um teto numérico imposto pelo usuário. Após investigação/correção,
  registrar uma confirmação adicional como operação própria dentro do objetivo
  já autorizado, sem exigir novo portão rotineiro de implementação.
- 2026-11-18 (IA): comunicar a segunda tentativa antes de executar; não inferir
  aceite das recomendações, autorização de memória ou custo/modelo verificados.
- 2026-11-18 (IA): usar o CAP renovado em codex-runtime-home-capability.json,
  pois o guard passou a reconhecer os14artefatos nativos por metadados.

## e2e

Critérios /1–/4: login/probe0, três trechos/91bytes; run248f04ae…18054
complete/no-proposals/exit0, zero propostas. Uma tentativa adicional,
total2runs, sem retry. Raw357bytes/4eventos sem erro/ferramentas.
Checks locais23/0 e independentes41/0;13hashes protegidos preservados,
incluindo memória e primeira tentativa. Custo/modelo efetivo/inferências null.
Gate59arquivos/6026PASS/0FAIL/exit0 com4jobs; falha anterior preservada.
Entrega técnica concluída, sem aprendizado demonstrado ou aceite de E9.
Sem aplicação de memória, agendamento ou Git mutante. Atualização manual de
status ocorre após conferir preservação, não incorpora conteúdo do modelo.
Evidência local: docs/audora/e2e/e2e-piloto-codex-confirmacao.md.

## feedback-reprovacao

