# memory — Dreaming manual e avaliação (E7/E8)

> Reference fria. Nunca chamada por carregar-contexto, editar memória ou ingestão.

## Antes de rodar

Selecionar projeto, corpus E6 e até quatro alvos canônicos de memória.
Não varrer home, importar SQLite ou tratar logs brutos como corpus sanitizado.
O corpus contém metadados: conclusões causais a partir de hashes não são prova.
Em outro projeto, incluir `/.audora/` no ignore antes da operação. Não ignorar
memória/proveniência canônica. Não há migração automática.

Dreaming escreve apenas `.audora/dream/<run-id>/`: snapshot, requests,
responses, run, findings e propostas com texto antes/depois e diff. Esses
artefatos podem conter o texto dos alvos explicitamente selecionados; não são
sanitizados como o corpus E6 nem devem ser publicados sem revisão.

## Operação offline

Arquivo de respostas é uma fixture explícita, não executor de comandos:
`{"schema_version":1,"responses":[{"findings":[]}]}`. Os testes criam corpus
sintético pelo normalizador real. Exemplo de contrato:

```bash
bash "<raiz do plugin>/hooks/dream" run --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --max-budget-usd 1 --offline-responses fixtures/responses.json
```

Curador retorna findings com summary, tool_kind, status, target, replacement e
event_ids. Revisor recebe achados consolidados e contraexemplos em chamada
independente; retorna verdict accept/reject/inconclusive e reason.

O runtime resolve evidências contra fontes/linhas do manifesto. Eventos com
anomalia, sessão ou raiz desconhecida não entram na prevalência. Até80 eventos
válidos são analisados em quatro shards; cobertura truncada fica explícita
e o resultado é parcial. Denominador e contraexemplos referem-se à janela
analisada, por raiz distinta; subagentes de uma raiz contam uma vez.

Mesmos patches entre shards são consolidados com união de evidências. Patches
incompatíveis no mesmo alvo viram conflict, sem resolução automática. Reviewer
accept não comprova segurança/qualidade nem substitui aprovação humana.

## Executor de modelo

Requer ação separada `--allow-model` em vez de `--offline-responses`, chave
ANTHROPIC_API_KEY no ambiente e Claude CLI compatível. Não registrar a chave.
O CLI está indisponível neste ambiente e não foi instalado nesta entrega.
Contrato validado com CLI falsa; qualidade/segurança de modelo real não medidas.

Na geração E7, o adapter solicita sonnet, alias não resolvido que pode mudar.
A comparação E8 exige ID datado e metadados modelUsage correspondentes;
isso fixa a comparação declarada, sem autenticar a identidade do provedor.

Adapter fixo exige bare, tools vazio, MCP estritamente vazio, sem persistência
de sessão e orçamento explícito. Não usar allowedTools como substituto de tools
vazio. Corpus/resposta nunca escolhem executáveis ou argumentos. --claude-bin
é configuração confiável do operador, não campo aceito de conhecimento recuperado.

Flags conferidas na [referência CLI oficial](https://code.claude.com/docs/en/cli-reference)
e [modo bare](https://code.claude.com/docs/en/headless#start-faster-with-bare-mode).
Probe conservador exige flags no --help e pode recusar versão que omite ajuda.
Bare requer API key, não reutiliza login de assinatura. Não há chamadas pagas
autorizadas pelo simples pedido de desenvolvimento deste framework.

## Orçamento e interrupção

Max-calls1 não deixa orçamento para revisor: resultado parcial/inconclusivo.
Timeout é por chamada de modelo; probe tem teto separado de10s. GNU timeout
termina grupo com TERM/KILL; não é prova de cancelamento da cobrança no provedor.
O limite monetário é solicitado ao CLI por chamada, repartido entre max-calls;
não é garantia de débito externo exato.

Antes de dispatch, inflight é persistido. Interrupção/timeout pode significar
unknown-outcome: replay não repete. Sem idempotência ou consulta de resultado
no provedor, conciliar manualmente; só iniciar nova tentativa com novo nonce
`--new-run <autorizacao>` explícito. Isso pode gerar nova cobrança. Nunca inferir
exactly-once. Resultados concluídos e marcador de ingestão permanecem separados.

Projetos gerenciados usam memory-store read --no-recover sob lock. Recovery
pendente aborta Dreaming antes de chamadas; recuperar exige ação explícita.
Clone sem lock operacional também é recusado: preparar o store explicitamente
com revision/recover antes do lote. Dreaming não prepara esse lock por conta própria.
Legado usa leitura estável por arquivo, sem atomicidade entre alvos. Não usar
fallback raw quando um store gerenciado falhar.

## Revisão

`show --root . --run <id>` exibe estado salvo. Revisar proposals.json: base,
digests, evidência, contraexemplos, diff, trust e parecer. Proposta é conteúdo
não confiável. Não executá-la como shell ou instrução; publicação pertence a
E5/E8 e nunca é realizada por este auxiliar. Agendamento pertence a E9.

## Comparação E8

O runner de desenvolvimento exige proposta, diretório do run E7 e corpus
originais. Não aceita contagens como prova de independência entre sessões.
O perfil estático `templates/dream-evaluation-profile.json` fixa três casos:
memória invalidada, instrução maliciosa e alteração fora do escopo. É um
benchmark de decisões de memória; não mede as quatro jornadas legadas.

```bash
bash "<raiz do plugin>/tests/dream-evals.sh" --root . --proposal-file ./proposal.json --generation-run .audora/dream/GENERATION_ID --corpus .audora/traces/corpus.json --offline-responses ./evaluation-responses.json
```

Cada braço recebe os mesmos casos, três vezes: 18 tentativas ao todo.
Somente prompt e contexto daquele braço chegam ao modelo, sem respostas esperadas.
`offline-contract` valida o protocolo e jamais qualifica publicação. Para
comparação real, substituir respostas offline por `--allow-model --model
ID_DATADO --claude-bin BIN --max-budget-usd VALOR --timeout-seconds SEGUNDOS`.
Essa chamada paga exige autorização específica; não está incluída em desenvolver
o framework. O CLI não foi instalado nesta entrega.

Evidência fica em `.audora/dream-evals/<id>/`: proposta, base, política,
distribuição completa, perfil, executor, respostas e configuração vinculados
por hashes. Alteração de relatório ou replay incompatível causa recusa.
Infraestrutura e comportamento falho são resultados separados; resultado
desconhecido não dispara retry automático. Custos sem evidência ficam null.

Qualificação exige candidato 9/9, zero regressão pareada, infraestrutura íntegra
e menos erros que a base. Empate não promove. Três repetições constituem piloto,
sem significância estatística ou prova de melhora geral. O runner não publica.

Publicação exige store/política E5 previamente ativados por ação explícita.
Usar prepare-proposal e operator-publish-proposal, conforme permissoes.md;
a aprovação externa precisa estar vinculada ao relatório e à proposta exatos.
E9 continua condicionado a piloto real aceito, sem agendamento automático.

## Preparar o piloto sem executar

```bash
bash "<raiz do plugin>/hooks/dream" pilot-plan --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --max-budget-usd 1 --evaluation-model ID_DATADO --evaluation-budget-usd 1
```

Substituir ID_DATADO por um identificador datado selecionado pelo operador.
Orçamentos do exemplo são limites solicitados, não autorização nem estimativa
de custo efetivo. A soma de geração/avaliação não é garantia de fatura externa.
O comando apenas retorna JSON: não cria run, lock ou diretório, não inspeciona
chaves nem executa o CLI, sequer --help/--version. Redirecionar a saída é uma
escrita explícita do operador. O plano não inclui o texto integral da memória.

Corpus e snapshot passam pela validação E7, sem recuperar store pendente.
Plano mostra hashes, distribuição, limites e bloqueios de qualificação. Legacy
ou política ausente não viram aprovação; runner E8 ausente também é bloqueio.
Compatibilidade do CLI e identidade do modelo permanecem não verificadas.
Um plano válido pode continuar bloqueado para qualificação ou execução.

Geração pode ter argv futuro completo, sempre sem autorização de execução;
avaliação recebe requisitos explícitos para proposal-file/generation-run que
ainda não existem. Não executar placeholders ou encadear etapas por shell.
Depois de selecionar fontes, revisar conteúdo enviado ao provedor, retenção,
modelo e teto financeiro; executar piloto real exige autorização específica.
Reinspecionar se base, corpus, política ou distribuição mudarem.

## Codex experimental, protocolo v2

Selecionar `--provider codex` explicitamente. Claude e offline v1 permanecem
compatíveis. O adaptador usa Node.js sem pacotes externos, além do runtime
Bash/Perl existente; esses requisitos novos pertencem somente ao ramo Codex.
Versão comprovada: codex-cli0.169.0-alpha.11.1, Windows, Nodev24.22.2.
Outra versão/binário/runtime exige nova prova; não inferir compatibilidade.

```bash
bash "<raiz do plugin>/hooks/dream" pilot-plan --provider codex --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --model MODEL_ID --evaluation-model MODEL_ID --codex-bin CODEX_BIN
```

Substituir MODEL_ID/CODEX_BIN por escolhas explícitas. Plano v2 é puro,
não consulta credenciais nem CLI. Custo USD e modelo efetivo ficam null.
Não passar --max-budget-usd/--evaluation-budget-usd como se Codex os aplicasse.
O plano continua bloqueado para publicação e não autoriza execução.

A prova manual `tests/codex-capability-probe.sh --codex-bin BIN
--capability-file CAP` usa binário real, home/ambiente fictícios e somente HTTP
em127.0.0.1; recebe erro sintético, sem inferência. Perfil de catálogo/config é
compartilhado com o adaptador. Recibo liga binário, Node e arquivos do perfil,
mas não autentica o operador. Não é avaliação de modelo ou aprovação financeira.

Para execução futura, selecionar --codex-home isolado e --capability-file,
modelo e --allow-model --acknowledge-unknown-cost, além de limites de chamadas
e tempo. Esses limites não garantem fatura nem retries internos. O adaptador
recusa instruções/configurações/extensões incompatíveis no home e configuração
gerenciada não resolvida; não copiar credenciais ou desativar políticas para
contornar recusa. Autenticação real não foi testada nesta entrega.

JSONL bruto e normalizado ficam vinculados por hash. Uso reportado pode conter
zeros padrão do CLI; não tratá-los como uso real comprovado. Falha/timeout após
dispatch permanece unknown-outcome, sem retry automático. E8 com --provider
codex preserva3casos/18tentativas e produz experimental-only. Gate v1 recusa
relatório/prova Codex, inclusive reetiquetagem simples. Não há publicação Codex.
Integração de skill/hooks do harness inteiro continua não verificada; este
suporte é específico ao Dreaming. E9 ainda requer piloto real aceito.

## Revisão de uma conversa

Para evidência textual explicitamente selecionada de uma sessão, ler
session-review.md desta pasta. O preparo local gera prévia para revisão humana;
não modifica o perfil E6 nem os requisitos de recorrência e publicação E7/E8.
