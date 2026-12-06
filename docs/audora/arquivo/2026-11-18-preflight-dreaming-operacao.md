---
id: preflight-dreaming-operacao
estado: delivered
origem: humano
depende-de: [evolucao-contexto-memoria, piloto-codex-confirmacao]
arquivos: [MEMORY.md, PRD.md, CHANGELOG.md, hooks/dream, hooks/doctor, templates/dream-lifecycle-plan-schema.json, tests/test-dream-lifecycle.sh, README.md, README.pt-BR.md]
keywords: [dreaming, incremental, preflight, corpus, e9]
resumo: Comparar corpora sanitizados por evento sem chamar modelos ou presumir progresso e aceite do piloto.
atualizado-em: 2026-11-18
---

# preflight-dreaming-operacao

## objetivo

Preparar a decisão incremental da E9 com comparação local, determinística e
sem efeitos. Categoria HIGH por introduzir contrato operacional público.
Amostra anterior sem propostas não aceita piloto nem libera operação E9.

## criterios-aceite

- **preflight-dreaming-operacao/1** — QUANDO comparar corpora selecionados O SISTEMA DEVE validar ambos com as mesmas regras E6/E7, exigir projeto e harness compatíveis e preservar arquivos, sem ler memória canônica, ingerir logs ou executar/sondar modelos.
- **preflight-dreaming-operacao/2** — QUANDO identificar diferenças O SISTEMA DEVE distinguir eventos adicionados, alterados, removidos, com evidência alterada e inalterados, usando fingerprint semântico separado do vínculo de evidência e sem tratar comparação como processamento concluído.
- **preflight-dreaming-operacao/3** — QUANDO resultado, status, sessão, raiz ou anomalia mudarem mantendo o ID O SISTEMA DEVE recalcular novidade e elegibilidade, excluindo anômalos e sessões ou raízes desconhecidas sem fabricar recorrência.
- **preflight-dreaming-operacao/4** — QUANDO limitar a janela O SISTEMA DEVE calcular o delta antes do corte de 80 eventos, mostrar o saldo pendente e não propor reprocessamento por mera reordenação ou mudança só de uso/evidência.
- **preflight-dreaming-operacao/5** — QUANDO não houver novidade elegível O SISTEMA DEVE retornar no-new-events sem chamar executor, sem avançar checkpoint e sem marcar eventos como processados; remoções ou perda de elegibilidade devem exigir reconciliação explícita.
- **preflight-dreaming-operacao/6** — QUANDO produzir o plano O SISTEMA DEVE vincular raiz, entradas e comparador por hashes, expor limites e ausência de autorização, manter publicação e execução indisponíveis e recusar flags de execução ou histórico de runs como autorização.
- **preflight-dreaming-operacao/7** — QUANDO validar a entrega O SISTEMA DEVE demonstrar RED/GREEN independente, regressões E7/E8/Codex, gate completo e comparação local do corpus já autorizado, sem nova inferência ou alteração Git.

## fora-de-escopo

Aceitar piloto vazio como aprendizado; chamar modelos; selecionar novos trechos;
marcar processados; watermark persistente; lock/lease; cobrança/retry; cancelar
chamadas; apagar/revogar evidências; ativar E9, store, política ou scheduler;
ingestão de outras conversas; commit/push/merge ou instalação pessoal.

## decisoes

- 2026-11-18 (humano): "segue" após informar integração concluída e pendências.
- 2026-11-18 (humano): "Manter somente esta conversa"; não preparar prévia
  de outros históricos. A restrição de dados permanece no próximo piloto.
- 2026-11-18 (IA): implementar preparação offline dentro da continuação;
  não atribuir aceite de piloto ou nova aprovação de dados/modelo ao humano.
- 2026-11-18 (IA): corpus anterior é comparação observada, não checkpoint de
  execução. Arquivos não demonstram que um modelo analisou ou aprendeu algo.
- 2026-11-18 (IA): sem fingerprints de evidência no delta semântico; acrescentar
  uso ou referências não deve induzir uma futura cobrança por evento idêntico.
- 2026-11-18 (IA): reutilizar validador E7 antes de snapshots e dispatch,
  com comparador separado e sem alterar schemas ou runs históricos.

## e2e

Critérios /1–/6: RED2PASS/2FAIL/exit1 e GREEN independente359PASS/0FAIL/exit0,
sem editar testes anteriores. /7: gate60arquivos/6385PASS/0FAIL/exit0 em1113s,
revisão1passagem/0bloqueantes, sem reverificação. Corpus autorizado44eventos,
0elegíveis/0novos; hashes protegidos e runs preservados,0execuções de modelo.
Primeiro gate6164/3 durante intervalo com suspensão do Windows preservado;
causa exata das falhas de builder não provada. Confirmação sem mudar produto.
Solicitação temporária de sistema ativo liberada; sem configuração pessoal.
Ressalva: prólogo verifica .audora/dream, podendo recusar aliases sem ler runs.
Entrega de preparação concluída; operação E9/piloto útil continuam pendentes.
Relatório local: docs/audora/e2e/e2e-preflight-dreaming-operacao.md.

## feedback-reprovacao
