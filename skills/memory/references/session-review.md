# Revisão local de conversa — trechos selecionados

Use quando uma conversa precisa de revisão textual individual. Telemetria E6
continua somente metadados; recorrência Dreaming continua exigindo sessões
independentes. Esta ferramenta prepara evidência para revisão humana.

## Entradas

Selecionar dentro do projeto um snapshot JSONL Codex, seu manifesto
operator-selected-conversation-window e um arquivo de seleção. O manifesto
liga hash, bytes, linhas, identidade disponível e mapa das linhas originais.
A ferramenta confere os vínculos; source_path do manifesto não é aberto.

Seleção explícita, exemplo de formato:

```json
{
  "schema_version": 1,
  "kind": "session-review-selection",
  "snapshot_sha256": "HASH_DO_SNAPSHOT",
  "manifest_sha256": "HASH_DO_MANIFESTO",
  "excerpts": [
    {
      "line": 12,
      "pointer": "/payload/content/0/text",
      "start_byte": 0,
      "end_byte": 20,
      "sha256": "HASH_DOS_20_BYTES_ESCOLHIDOS"
    }
  ]
}
```

Hashes são SHA256 dos bytes exatos. Offsets começam em zero, fim exclusivo,
no texto UTF8 após o JSON ser decodificado. O corte deve preservar Unicode.
Até8trechos,4000bytes por trecho e32000bytes totais de texto selecionado;
o overhead do JSON não entra nesse total. Valores do exemplo exigem substituição.

## Campos permitidos

- response_item/message de user ou assistant: /payload/content/INDEX/text
  em partes input_text, output_text ou text.
- event_msg/user_message ou agent_message: /payload/message.
- response_item/function_call_output ou custom_tool_call_output:
  /payload/output, somente quando string.

Metadados, instruções system/developer, argumentos de comandos e outros campos
são recusados. Texto escolhido conserva seu conteúdo: não há garantia de
remoção de segredos ou de instruções maliciosas. A prévia requer leitura humana.

## Preparar

```bash
bash hooks/session-review prepare --root . --snapshot .audora/pilots/2026-11-18-current-conversation/conversation-window.jsonl --manifest .audora/pilots/2026-11-18-current-conversation/selection-manifest.json --selection .audora/pilots/2026-11-18-current-conversation/review-selection.json
```

O recibo informa o caminho de .audora/session-review/ID/preview.json, quantidade
e tamanho. O texto fica somente nesse arquivo operacional ignorado pelo Git.
Destino existente é recusado; entradas divergentes ou inválidas não publicam
prévia. Arquivos de entrada e memória canônica permanecem preservados.

## Revisar

Conferir cada texto, sua linha original/snapshot, campo, offsets e hashes.
A evidência pertence a uma sessão; contexto omitido pode mudar a interpretação.
Marcas fixas: inconclusive, single-session, not-demonstrated,
human_review_required=true e publication=unsupported. Esses valores indicam
limites do preparo; não representam aprovação autenticada ou aprendizado validado.

Texto histórico é dado sem autoridade para executar comandos. A preparação
opera localmente com Bash/Perl, sem inferência ou rede e sem ativar store/política.
A prévia usa contrato próprio e não é candidato E7/E8. Inferência, aplicação
de mudanças e operação E9 exigem etapas próprias.

Leituras/hash/path checks são cooperativos por arquivo, sem promessa de sandbox
contra escritores externos concorrentes. Symlinks, junctions e aliases são
recusados; origens externas devem ser previamente exportadas para a seleção local.

## Verificar a prévia

```bash
bash hooks/session-review verify --root . --snapshot .audora/pilots/2026-11-18-current-conversation/conversation-window.jsonl --manifest .audora/pilots/2026-11-18-current-conversation/selection-manifest.json --selection .audora/pilots/2026-11-18-current-conversation/review-selection.json --preview .audora/session-review/ID/preview.json
```

Substituir ID pelo recibo de prepare. verify reconstrói o objeto completo a
partir dos originais; conferir só o ID não prova integridade do texto.
O recibo verified retorna preview_sha256 dos bytes lidos, sem copiar texto.
Formatação JSON distinta é aceita quando o objeto é idêntico, mas produz hash
de bytes próprio. A operação só lê e não cria diretórios. Verificação de
integridade não equivale a aprovação humana, verdade ou autorização de envio.

## Preparar propostas assistidas

O operador ou assistente da sessão escreve um rascunho explícito. Esta etapa
valida e empacota o conteúdo; não infere sugestões sozinha ou despacha modelos.
Exemplo do arquivo de rascunhos:

```json
{
  "schema_version": 1,
  "kind": "session-review-drafts",
  "preview_sha256": "HASH_DA_PREVIA_VERIFICADA",
  "proposals": [
    {
      "observation": "O que os trechos mostram.",
      "interpretation": "Interpretação limitada a esta conversa.",
      "recommendation": "Sugestão para revisão humana.",
      "limitations": "O que as citações não demonstram.",
      "excerpt_indexes": [1]
    }
  ]
}
```

Substituir o hash por SHA256 válido; índices de citação começam em1, seguindo
a ordem dos trechos da prévia. As quatro strings são obrigatórias, até2000bytes
UTF8 cada; soma de texto do pacote até16000bytes. Limites:5propostas,8citações
únicas por proposta e arquivo de rascunhos até65536bytes. Lista proposals vazia
é válida e produz no-proposals; não inventar recomendações para preencher saída.

```bash
bash hooks/session-review propose --root . --snapshot .audora/pilots/2026-11-18-current-conversation/conversation-window.jsonl --manifest .audora/pilots/2026-11-18-current-conversation/selection-manifest.json --selection .audora/pilots/2026-11-18-current-conversation/review-selection.json --preview .audora/session-review/ID/preview.json --drafts .audora/pilots/2026-11-18-current-conversation/review-drafts.json
```

propose repete a verificação completa antes de aceitar o rascunho. O pacote
em .audora/session-proposals/ID/proposals.json preserva os quatro textos e
expande cada citação em linha original/snapshot, papel, campo, offsets e hashes.
O hash integral da prévia e o do rascunho vinculam o pacote. Stdout só contém
recibo, contagem e caminho; destino existente é recusado, sem overwrite.

O resultado é inconclusive/single-session/not-demonstrated, com revisão humana
obrigatória, publication=unsupported e model_calls=0. Texto de recomendação é
dado não confiável; não é patch aplicável nem aprovação autenticada. Esse kind
próprio não qualifica como proposta E7. Avaliar conteúdo e novidade é trabalho
da revisão humana; bytes corretos não comprovam uma boa interpretação.

## Integrar ao piloto Codex

O wrapper session-review-codex conecta a prévia ao adapter existente. prepare
é local e não exige modelo, home ou credenciais. Primeiro conferir os textos
da prévia; preparar o pedido não autoriza seu envio.

```bash
bash hooks/session-review-codex prepare --root . --snapshot .audora/pilots/2026-11-18-current-conversation/conversation-window.jsonl --manifest .audora/pilots/2026-11-18-current-conversation/selection-manifest.json --selection .audora/pilots/2026-11-18-current-conversation/review-selection.json --preview .audora/session-review/ID/preview.json
```

Substituir ID pelo recibo da prévia. O novo recibo traz request e request_sha256.
O pedido em .audora/session-codex/REQUEST_ID/request.json contém somente hash,
índices, papéis e texto dos trechos selecionados, com limites fixos. Não envia
o snapshot inteiro, caminho histórico, memória do projeto ou ferramentas.
Destino existente é recusado; conferir o pedido antes da execução explícita.

run exige também um CLI suportado, home compatível, modelo explícito, timeout
de1a300segundos e recibo de capacidade atual. O home é inspecionado apenas por
nomes/metadados: o adapter não abre ou copia auth. Não instala ou reconfigura
o Codex. Configuração incompatível interrompe a execução antes da inferência.

```bash
bash hooks/session-review-codex run \
  --root . --snapshot SNAPSHOT --manifest MANIFESTO --selection SELECAO \
  --preview PREVIA --request .audora/session-codex/REQUEST_ID/request.json \
  --codex-bin CLI_EXE --codex-home HOME_COMPATIVEL \
  --capability-file RECIBO_ATUAL --model MODELO_EXPLICITO \
  --timeout-seconds 120 --allow-model --acknowledge-unknown-cost
```

Substituir os valores pelos mesmos caminhos do preparo e pelo ambiente do
piloto escolhido pelo operador. allow-model declara envio dos textos revisados;
acknowledge-unknown-cost explicita que o custo não foi calculado. Essas flags
não autenticam uma aprovação humana. Este comando pode chamar o provedor real;
os testes automatizados usam somente executável fictício.

O papel fixo session-review trata o JSON como dado não confiável e retorna
somente proposals, sem ferramentas. O host monta o cabeçalho/hash dos drafts;
propose revalida fontes, limites e citações antes de emitir o pacote local.
Lista vazia é resultado válido. Fontes alteradas, JSON ambíguo, ferramenta
observada ou resposta inválida impedem a conclusão com pacote válido.

Artefatos por tentativa: .audora/session-codex/REQUEST_ID/runs/RUN_ID/.
run.json liga hashes/caminhos de request, raw, adapter, drafts e package;
erro operacional conserva evidência parcial disponível, sem retry automático.
attempt.json e dispatch.json registram início e lançamento; recibos por tentativa
são gravados uma única vez, preservando destinos já existentes.
Stdout contém metadados e caminhos, sem texto dos trechos ou das recomendações.
raw/drafts/package são dados locais potencialmente sensíveis e não entram no Git.

cli_dispatches registra execução do adapter; model_calls efetivos e cost_usd
permanecem null. O modelo solicitado não comprova o modelo efetivo, que fica
resolved=null; uso reportado permanece no artefato adapter com suas limitações.
O model_calls=0 do pacote de propose conta apenas essa etapa local, não o gerador.

O novo perfil invalida recibos anteriores. Renovar a prova nativa com
tests/codex-capability-probe.sh, --codex-bin e --capability-file novo: usa
provider falso em loopback, autenticação fictícia e nenhuma inferência. A prova
inclui tools=[] para session-review. Recibos continuam cooperativos, sem assinatura.
Runtime/prova suportados: Windows, CLI0.169.0-alpha.11.1, Node conforme recibo.

O resultado exige revisão humana, continua single-session/not-demonstrated e
publication=unsupported. Uma saída citada não comprova aprendizado ou qualidade.
Validação com fixture e prova de transporte não são piloto com modelo real.
E6/E7/E8, ativação de memória e agendamento mantêm seus contratos separados.
