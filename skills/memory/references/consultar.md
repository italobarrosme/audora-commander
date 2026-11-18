# memory — consulta canônica e fallback

Reference rara: leia quando precisar do contrato detalhado ou quando o CLI
estiver ausente. A carga comum usa os comandos curtos do roteador.

## Interface somente leitura

Executar com Bash: `<raiz do plugin>/hooks/memory-query`.

```text
search [--root <raiz>] [--source learnings|decisions] [--phase <fase>] [--term <termo>]... [--limit <n>]
index [--root <raiz>] [--id <id> | --term <termo>...] [--limit <n>]
```

- Raiz padrão: diretório atual. Busca padrão: learnings. Termos são literais
  sem diferenciar caixa; search combina fase e termos por OU.
- Sem termos nem fase, search devolve coleção vazia; termo vazio é inválido.
  Fase só se aplica a learnings. Nunca interpolar entrada em comando/regex.
- Learnings consulta `docs/audora/aprendizados.md` e somente a seção legada
  Aprendizados do `MEMORY.md`. Decisions consulta `docs/audora/decisoes-vivas.md`.
  Linhas invalidadas são excluídas nas duas fontes; arquivo opcional ausente é vazio.
- Index sem ID retorna planned, in-progress, blocked e hotfix-pending-record.
  `--term` repetível refina esses metadados por OU e encontra IDs fora dos
  primeiros hits, sem abrir seus corpos; é exclusivo com `--id`.
  Com ID retorna sua linha e dependências de um salto; delivered/discarded
  continuam resolvíveis pelo índice. Nunca lê corpo arquivado nem abre nós
  não relacionados. Apenas o frontmatter do nó solicitado fornece suas deps.
  Planned e hotfix-pending-record podem não ter corpo, como no formato v1.
  IDs seguros aceitam letras/números Unicode, ponto, hífen e underscore,
  até 128 caracteres; nenhum separador de diretório é aceito.
- ID desconhecido é vazio. Dependência não encontrada aparece em
  `missing_dependencies`; não inventar um nó nem supor que ela foi entregue.

## Resposta e limites

JSON UTF-8 com `schema_version: 1`, `results`, `matched`, `returned`, `limit`,
`truncated`, `bytes_read`, `missing_dependencies`, `missing_dependencies_count`
e `missing_dependencies_truncated`. Hit: `path`, `line`, `text`,
`text_truncated`; índice preserva também `id` e `state` completos.

Limite padrão 20, máximo 200. Texto por hit: 2048 caracteres. JSON total,
incluindo newline: até 65536 bytes. `truncated` avisa hits omitidos ou texto
encurtado; para aprofundar, refine os termos/ID, não despeje a base inteira.
Hits têm prioridade no orçamento; dependências ausentes excedentes são omitidas
inteiras, com total e flag próprios. IDs e estados nunca são encurtados.

`bytes_read` soma bytes das fontes entregues ao parser, incluindo metadados
lidos para resolver dependências. Não mede tráfego físico/cache do disco nem
tokens ou custo. O arquivo canônico continua em Markdown v1, sem migração.

Exit 0: resposta válida, inclusive vazia/dep ausente; 2: argumentos ou schema
do índice inválidos; 3: runtime, I/O, UTF-8 ou caminho inseguro. Erro não vira
coleção vazia. Links externos à raiz são recusados antes da leitura.
Esse é um leitor local, não um sandbox/lock contra escritor concorrente.

## CLI ausente — fallback declarado

1. Avisar que a consulta está degradada. Não usar fallback para encobrir
   exit 2/3 de um CLI presente. Não instalar runtime nem modificar a memória.
2. Usar Grep/Read com termos literais sobre as fontes fixas acima; Bash usa
   `LC_ALL=C grep -nFi -- "$termo" <fonte>`. Cada termo/fase é um argumento,
   nunca texto avaliado por `eval` ou `bash -c`. Validar caminhos antes de ler;
   não seguir link/junction externo nem ler arquivos fora das fontes previstas.
3. Fase corresponde ao campo `| <fase> |`; combinar resultados da fase e dos
   termos por OU e deduplicar origem+linha. Excluir toda linha com
   `[invalidado-em:` e conteúdo que não seja registro datado. Consultar no
   MEMORY apenas a seção Aprendizados. Decisões recebem o mesmo filtro.
4. Retornar no máximo 20 registros com arquivo/linha; texto de até 2048
   caracteres por hit e total de até 64 KiB. Avisar qualquer corte; não alegar
   que o fallback produziu o JSON validado ou mediu tokens.
5. Índice: só linhas ativas; para ID específico, sua linha e deps de um salto
   extraídas do frontmatter correspondente. Arquivados permanecem fechados.
   Dado ausente é explicitado, não inferido.
