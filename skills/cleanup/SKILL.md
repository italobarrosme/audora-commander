---
name: cleanup
description: 'Use quando o humano pedir limpeza ou faxina do processo num projeto com MEMORY — nós planned órfãos, spec, plano e relatório e2e de nó entregue, depuração velha, arquivo de docs/audora/ sem referência e link quebrado.'
---

# cleanup — faxina das sobras do processo

```
LEI DE FERRO: NADA SAI SEM APROVAÇÃO EXPLÍCITA DO LOTE — E O LOTE SAI NUM COMMIT SÓ
```

**Princípio**: só sai o que não é mais usado: nunca arquivo que o framework
lê nem conteúdo que afeta aprendizado ou critério sem outra cópia viva.

**Anuncie ao começar:** "Usando cleanup para varrer as sobras do processo."

Skill-ferramenta, invocada pelo humano em qualquer projeto com `MEMORY.md`.
O mecânico (classificar, conferir o git, apagar, trocar link, commitar,
desfazer) mora no script `hooks/cleanup` da **raiz do plugin** — dois níveis
acima do diretório base desta skill (o Skill tool imprime esse diretório ao
carregar). O julgamento semântico fica aqui. Rode tudo na raiz do projeto.

**Modo gerenciado E5:** com transactions/store.json ou estado transacional
parcial, não usar o fluxo legado abaixo. Ler a reference da skill memory
`references/permissoes.md`: managed-plan/managed-apply usam request canônico,
aprovação externa e CAS, sem Git. Artefatos efêmeros não são suportados nesse
caminho. A aprovação do lote não autoriza Git implicitamente; publicação é
ação do operador, nunca efeito de uma proposta ou do revisor.

## O que a varredura acha

| tipo | o que é |
|---|---|
| planned órfão | nó planned já entregue/absorvido por um delivered, ou que cita alvo que existiu e não existe mais |
| spec de nó entregue | `docs/audora/specs/<id>-escopo.md` de nó delivered |
| plano arquivado | `docs/audora/planos/arquivo/plano-<id>.md` de nó delivered |
| relatório e2e | `docs/audora/e2e/e2e-<id>.md` de nó delivered |
| depuração velha | `docs/audora/depuracao/*` sem nó vivo ligado (não citada no índice nem em nó de `docs/audora/memory/`) |
| sem referência | arquivo de `docs/audora/` que nenhum documento vivo cita (índice, nós vivos, decisões vivas, skills, PRD, READMEs) |
| link quebrado | link em `MEMORY.md` (fora da seção Aprendizados e de `docs/audora/aprendizados.md`) ou `docs/audora/` para arquivo que existiu no histórico e não existe mais (fora de frontmatter e de bloco de código) |
| sem volta (fora do git) | spec, plano e e2e (com a pasta de evidência) de nó delivered ou discarded e caçada sem nó vivo, só no disco — apagar não tem volta no git |

Nó planned, in-progress ou blocked nunca tem spec, plano ou e2e listado.

Nunca entram — o framework os lê: `MEMORY.md`, nós (`docs/audora/memory/`,
`docs/audora/arquivo/`), `docs/audora/decisoes-vivas.md` e
`docs/audora/aprendizados.md`; nem arquivo fora de `docs/audora/`. O
`aplicar` recusa lote à mão que traga algum deles, sem alterar nada; planned
órfão aprovado segue apagando o próprio nó. Fora do lote, com aviso:
- `## mantido` — planned órfão com dependente vivo, e spec, plano arquivado ou relatório e2e que cita critério `<id>/<n>` sem cópia no nó arquivado (cópia = linha `- **<id>/<n>**` do nó);
- `## não tocado` — fora do git ou com mudança não commitada;
- `## nunca existiu` — link para caminho que nunca foi versionado (erro de digitação, exemplo ou fixture): aviso fora do lote, que o humano corrige à mão se quiser; o `aplicar` ignora a seção.

## Fluxo

1. **Pré-condição.** Sem `MEMORY.md` na raiz → recuse, aponte o bootstrap da skill memory e não altere nada (o script recusa igual, exit 1).
2. **Julgar os planned** (só as linhas do índice; `MEMORY.md` nunca inteiro):
   `grep -E '^- [^|]+ \| (planned|delivered) \|' MEMORY.md`
   Compare cada planned (título, resumo, keywords) com os delivered:
   - objetivo já entregue ou absorvido por um delivered → `--orfao <id>=absorvido por <id-delivered>`;
   - cita skill, arquivo ou feature que existiu e sumiu → confira no histórico que o alvo existiu (`git --literal-pathspecs log -1 --full-history --oneline HEAD -- <alvo>` não vazio; nunca de memória) e só então use `--orfao <id>=alvo ausente: <alvo>`. Alvo que nunca existiu é feature futura, não órfão.
   Na dúvida, NÃO marque: planned legítimo apagado é requisito perdido.
   O script só acha o caminho da coluna arquivos-chave que existiu no histórico e sumiu do disco; caminho que nunca existiu ele não lista.
3. **Varrer** (só lê, não altera nada):
   `bash "<raiz do plugin>/hooks/cleanup" varrer --orfao <id>=<motivo> --orfao <id>=<motivo>`
   (um `--orfao` por planned julgado; sem nenhum, rode só `varrer`).
   Linha `aviso: --orfao <id> ignorado` = o id não é planned no índice:
   reveja o julgamento.
4. **Apresentar.** Saída terminando em `cleanup: nada a limpar` → mostre os avisos que vierem antes (`## nunca existiu` e cia.), diga "nada a limpar" ao humano e pare: nada muda, nada é commitado. Senão, mostre o relatório inteiro como saiu, agrupado por tipo,
   e explique `## mantido`, `## não tocado` e `## nunca existiu` (ficam fora do lote).
   Seção `## sem volta (fora do git)` → avise que esses itens só existem no disco: apagados, não voltam.
5. **Aprovação.** Espere aprovação explícita do lote. O humano pode tirar itens: apague as linhas dele e mantenha o resto do relatório igual.
   Grave o lote aprovado num arquivo do scratchpad (ex.: `<scratchpad>/lote-cleanup.txt`).
   Humano reprovou ou tirou todos → não rode `aplicar`; nada muda, nada é commitado.
   Silêncio, "talvez" ou pergunta não são aprovação.
6. **Aplicar** o lote aprovado:
   `bash "<raiz do plugin>/hooks/cleanup" aplicar <lote>`
   O script relê o lote, confere de novo cada item (alvo existe, está no
   git, limpo, dentro de `docs/audora/`; link quebrado de alvo nunca
   versionado é recusado), apaga arquivos, troca cada link para eles pela nota
   `` `<caminho>` removido em AAAA-MM-DD pela cleanup — recuperável no git``,
   troca cada link quebrado pela nota
   `` `<caminho>` já não existia em AAAA-MM-DD (link limpo pela cleanup) — recuperável no git``,
   apaga a linha do planned órfão do índice (e o arquivo do nó, se houver),
   roda o `memory-validate` e faz 1 commit só com os caminhos do lote. O que
   já estava staged fica fora do commit.
7. **Reportar.**
   - Sucesso (`cleanup: commit <hash> — N item(ns) removido(s)`): diga o
     hash, a contagem e como desfazer: `git revert <hash>`.
   - Sobras locais (`cleanup: <M> sobra(s) local(is) apagada(s) do disco — sem volta`):
     o script as apaga só depois do commit; diga a contagem, sem `git revert` para elas.
   - Falha (`cleanup: falhou em: <item> — <motivo>`): o script já desfez
     tudo (árvore volta ao estado de antes do lote, nada commitado). Mostre
     o item e o motivo ao humano; não tente contornar à mão.

## Exceção registrada

O script apaga linha do índice — exceção aprovada à decisão viva "índice
editado pelo LLM, nunca gerado por script": ele só APAGA a linha planned
aprovada e valida o MEMORY antes do commit. Sem bash, a cleanup fica
indisponível: avise o humano, não faça a limpeza à mão.

## Red flags — pare e corrija

| Racionalização | Realidade |
|---|---|
| "Ninguém mais abre isso, pode sair" | Só sai o que não é mais usado. Arquivo que o framework lê, ou critério/aprendizado sem outra cópia viva, fica. |
| "O lote é óbvio, aplico direto" | Sem aprovação explícita do lote não roda `aplicar`. Nunca. |
| "Apago à mão, é mais rápido" | À mão não troca link, não valida o MEMORY, não desfaz na falha. Script. |
| "Esse planned parece velho, marco órfão" | Velho não é órfão. Só absorvido por delivered ou alvo ausente conferido no histórico. |
| "O arquivo está sujo, mas incluo assim mesmo" | Mudança não commitada é trabalho em andamento. Fica fora do lote. |
| "Falhou no meio, termino o resto à mão" | O script já desfez o lote. Mostre a falha ao humano e pare. |
| "Leio o MEMORY.md inteiro pra julgar" | Só as linhas planned e delivered do índice, por grep. |

## PRÓXIMA SKILL

Nenhuma fixa. Limpeza aplicada ou "nada a limpar" → devolver ao humano e
perguntar se há demanda a classificar (skill audora-commander). Chamada a
partir de uma sugestão da validate → a demanda dela já terminou; a cleanup
não reabre fase nenhuma.
