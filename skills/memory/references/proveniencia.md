# memory — proveniência opt-in (E3)

> Ler apenas para ativação explícita ou projeto que já usa este registro.
> A presença do auxiliar não ativa proveniência nem migra memória legada.

`hooks/memory-provenance` observa o sistema de arquivos. Não publica memória,
não autoriza uma edição, não executa Git e não substitui `memory-validate`.
Eventos sanitizados ficam em `docs/audora/provenance/`, para versionamento
junto à memória após revisão. Não ignorar essa pasta. `.audora/` é operacional;
antes de usá-la em outro projeto, incluir `/.audora/` no `.gitignore` local.
Esta entrega não altera o bootstrap ou projetos existentes automaticamente.

**Modo gerenciado E4:** se `docs/audora/provenance/transactions/store.json`
existir, ler `transacoes.md` antes de editar. Não usar Edit/Write direto nem
os comandos E3 de observação para contornar o gateway. O auxiliar E3 retorna
`managed_store_required` (exit1), inclusive em verify; isso não comprova a
integridade do marker. Usar revision/recover do memory-store; erro não permite
fallback legado. Ledger E3 histórico e proveniência transacional são distintos.

## Ativar e registrar

1. Confirmar a ativação no projeto e selecionar os alvos canônicos. Não
   varrer outros projetos nem importar logs. `origem: humano` continua sendo
   a origem do requisito; não é identidade do autor de uma escrita.
   Ledger existente não concede autorização por si só. `--before` seleciona
   explicitamente um snapshot local, inclusive externo, sem aliases de caminho.
2. `observe --root . --target MEMORY.md` registra o estado encontrado como
   legado ou drift, com autoria `unknown`. Acrescentar `--target` para cada
   nó, aprendizado ou decisão envolvida. Revisar os eventos gerados.
3. ANTES da edição, capturar todos os alvos da operação. Exemplo:

   ```bash
   mkdir -p .audora/provenance
   bash "<raiz do plugin>/hooks/memory-provenance" capture --root . --target MEMORY.md --target docs/audora/memory/exemplo.md > .audora/provenance/before.json
   ```

4. Editar e validar pela operação normal (`registrar-no`, delta, aprendizado
   ou sync). Capturar antes também de remoção/movimento; selecionar origem e
   destino. Respeitar a ordem nó primeiro, índice depois. Proveniência não
   transforma essas edições em transação nem bloqueia leitores externos.
5. Somente após a edição e validação terminarem:

   ```bash
   bash "<raiz do plugin>/hooks/memory-provenance" record --root . --before .audora/provenance/before.json --actor agent
   bash "<raiz do plugin>/hooks/memory-provenance" verify --root .
   ```

6. Conferir evento e revisão anterior. Claims `human`/`agent` são declarações
   não verificadas. Sem identidade ou sessão confiável, os campos verificados
   permanecem `unknown`; aprovação e publicação não são comprovadas. Não
   escrever aprovação humana dentro de um evento para simular autorização.

## Erros, drift e limites

- Falha de captura/registro: interromper a sequência e guardar a evidência.
  Não marcar publicação concluída, não reescrever evento e não atribuir a
  mudança automaticamente à última sessão.
- Drift: revisar as alterações encontradas e usar `observe` explicitamente
  para registrá-las como origem desconhecida. Não recapturar silenciosamente
  para esconder divergência ou snapshot obsoleto.
- Repetição idêntica concluída é reconhecida; outra revisão exige nova captura.
  Bifurcação ou adulteração do ledger requer revisão; não escolher um ramo
  automaticamente. O arquivo imutável não é lock global.
- Hash E3 identifica estado; não recupera os bytes anteriores. Snapshot de
  bytes, rollback e transação usam E4 opt-in. O modo E3 é cooperativo e
  pós-fato: Bash/editores podem contorná-lo, e nenhuma identidade é autenticada.
  `before_known` indica hash fornecido na captura, não prova independente dos
  bytes históricos. Quem reescreve todo o ledger pode recalcular seus digests.
- Nunca incluir conteúdo, segredos ou transcrição em evidência versionada.
  Evidência opcional é apenas digest; manter a fonte original sob sua política
  de acesso. Digest não garante retenção nem substitui a fonte.

Telemetria é outra operação opt-in: `hooks/trace-normalize`. Não chamar esse
auxiliar como efeito de carregar contexto, editar memória ou registrar evento.
