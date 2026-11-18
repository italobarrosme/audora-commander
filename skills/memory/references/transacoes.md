# memory — transações opt-in (E4)

> Ler somente para ativação explícita ou projeto com store.json gerenciado.
> Presença do executável não ativa, migra ou autentica a memória.

Política E5 ativa: ler permissoes.md antes de escrever. Não usar o modo E4
sem principal/aprovação como desvio; configuração parcial também deve parar.

## Ativação

`hooks/memory-store init --root R --acknowledge-raw-backups` inventaria a
memória canônica completa e cria proveniência transacional versionável em
`docs/audora/provenance/transactions/`. A flag reconhece um efeito concreto:
blobs guardam bytes originais em texto claro, inclusive revisões não commitadas.
Não são evidências sanitizadas nem cifradas. Revisar a política de dados do
projeto antes de ativar. Não executar init como efeito de carregar contexto.
Git, instalação pessoal e aprovação de publicação continuam operações distintas.

`.audora/` guarda lock e staging reconstruíveis; ignorá-la no Git não pode
eliminar a única cópia recuperável. Não apagar lockfile para liberar escritor.
Nunca editar registros, commits, blobs ou marker manualmente para resolver erro.

## Leitura e escrita

- `revision --root R`: obter revisão verificada do estado gerenciado.
- `read --root R --target P [--target P...] [--expected REV]`: snapshot dos
  alvos com revisão e bytes em content_base64; ausência válida é null/null.
  Sem alvos retorna todo inventário, portanto preferir seleção explícita.
  `--no-recover` exige lock existente e estado limpo, sem criar arquivos ou
  recuperar automaticamente; é o modo obrigatório de snapshot do Dreaming.
  Clone sem lock: preparar explicitamente com revision/recover antes do Dreaming.
- `transact --root R --request REQUEST.json`: request contém somente
  schema_version1, base_revision e changes com path/content_base64; null remove.
  Registrar nó e índice na MESMA transação, além dos alvos de delta/aprendizado
  ou sync envolvidos. O gateway valida a árvore candidata antes da aplicação.
- `rollback --root R --transaction ID --base REV`: nova transação inversa;
  não apaga histórico nem executa Git. Outra revisão exige revisar conflito.
- `recover --root R`: recuperar preparação/interrupção conhecida; não usar
  edição direta para forçar recuperação sobre drift externo.

Em modo gerenciado, registrar-no, delta, aprendizado, compactação e sync
precisam formar request e usar transact. A ordem procedural nó/índice vale na
árvore candidata; a visibilidade é conjunta apenas para leitores gerenciados.
Os hooks PostToolUse continuam validadores posteriores, não locks preventivos.
Não chamar comandos Git da documentação de sync sem autorização da sessão.

`memory-query` detecta o marker e lê via gateway, vinculando leituras à mesma
revisão. Conflito/erro interrompe a consulta, sem retornar conteúdo parcial ou
abrir arquivo diretamente. bytes_read continua medindo bytes do parser;
integrity_scope informa que o gateway também verifica a árvore canônica,
incluindo arquivos históricos fora da resposta. Não interpretar esse campo
como medição do I/O total, tokens, custo ou corpos arquivados enviados ao modelo.

## Erros e limites

Os clientes cooperativos usam lock compartilhado/exclusivo e CAS. Recuperação
precede a operação; após crash, registros e blobs permitem reconstrução mesmo
sem .audora. Drift diferente do antes/depois esperado interrompe a recuperação
e conserva evidências. Não fazer retry de escrita com uma base nova sem rever
o conflito. init interrompido mantém marker; não retornar ao modo legado.

A garantia não alcança Read/Bash/editores que ignorem o gateway. Não há sandbox
ou identidade autenticada. Publicação com política E5 segue permissoes.md. Flush dos arquivos não
equivale a promessa de recuperação de falha física de energia/fsync de diretório.
Clones precisam dos registros, commits e blobs, além da memória canônica;
hash isolado ou commit automático não substitui os bytes duráveis.
