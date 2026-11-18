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
