# audora-commander

[English](README.md) | **Português (Brasil)**

Plugin de Claude Code: framework de desenvolvimento de software assistido por
IA, guiado por 5 princípios:

1. **Memória Dinâmica** — MEMORY.md é a memória viva do produto (requisitos,
   decisões, aprendizados). Requisito não escrito não existe.
2. **Planejamento Just-in-Time** — plano nasce lendo o código atual, cobre uma
   demanda, morre depois dela.
3. **"O Quê" separado do "Como"** — escopo fecha em artefato escrito antes de
   qualquer código.
4. **Processo proporcional ao risco** — LIGHT, MEDIUM, HIGH e HOTFIX pagam
   cerimônias diferentes; portão de aprovação nunca escala para baixo.
5. **IA executa, humano decide** — portões explícitos, evidência fresca antes
   de qualquer "pronto".

## Para que serve

`audora-commander` transforma o Claude Code num processo de desenvolvimento
guiado, não só um autocomplete poderoso. Ele ataca um problema comum de codar
com IA sem estrutura: requisito que se perde entre conversas, plano que vira
código sem ninguém aprovar o escopo antes, e "pronto" que ninguém verificou
de verdade.

Instalado num projeto, o plugin adiciona 9 skills — 8 encadeadas, da
classificação de risco da demanda até o portão de validação final, mais uma faxina sob demanda — que
mantêm uma memória viva do produto (`MEMORY.md`), transformam escopo em
artefato escrito antes do código, e cobram evidência real (testes rodados,
e2e exercitado) antes de qualquer coisa ser dada como concluída.

Público-alvo: dev solo ou time pequeno construindo web/mobile/api com Claude
Code, que quer rigor de processo sem a burocracia de um processo pesado.

Fundamentos completos: [docs/fundamentos.md](docs/fundamentos.md).

## Pré-requisitos

- Claude Code CLI instalada (comando `claude` disponível no PATH).
- Git, para clonar o repositório. No Windows, use o
  [Git for Windows](https://git-scm.com/download/win) — ele fornece o bash
  usado pelo instalador e pelos hooks do plugin.

## Instalação

### Versão 0.17.0 — release local limpa (Claude Code e Codex)

Use um marketplace de release limpo contendo `plugins/audora-commander`:

```bash
claude plugin marketplace add "/path/to/audora/releases/0.17.0" --scope user
claude plugin install audora-commander@audora-commander-releases --scope user
codex plugin marketplace add "/path/to/audora/releases/0.17.0"
codex plugin add audora-commander@audora-commander-releases
```

Confira com `claude plugin list --json` e `codex plugin list --json` e abra
uma nova sessão. No Codex, a skill de entrada lê os procedimentos canônicos
sob demanda. O adaptador `procedures-only` não tem SessionStart ou guards de
memória automáticos; execute essas verificações explicitamente. O único hook
dele, a trava de leitura `leitura-guard`, só roda depois que você confiar nele em
/hooks; até lá o Codex o ignora sem avisar. Skills pessoais
existentes são preservadas. Veja os limites nas [notas da release](RELEASE.md).

Não instale um workspace de desenvolvimento que contenha `.audora`, credenciais,
conversas ou memória do projeto. O doctor da fonte verifica arquivos do produto;
ele não certifica arquivos extras como seguros para copiar ao cache do plugin.

### Opção A — script automático (somente fonte limpa)

Para um clone novo sem dados privados, rode o instalador dentro dessa pasta:

```bash
git clone https://github.com/italobarrosme/audora-commander.git
cd audora-commander
./install.sh
```

No Windows, sem precisar abrir o Git Bash manualmente, dá pra rodar
`install.cmd` direto (ele mesmo acha o Git Bash e delega para o
`install.sh`):

```
install.cmd
```

O script adiciona esta pasta como marketplace local
(`audora-commander-dev`) e instala o plugin `audora-commander`, tudo via CLI
não-interativa — sem precisar abrir uma sessão do Claude Code antes. A fonte
é verificada antes da CLI. Exit de sucesso sozinho não verifica os arquivos
instalados nem a integração dos hooks. Para comparar um destino escolhido,
use `./install.sh --verify-path "/path/to/installed-plugin"` (ou passe a mesma
flag a `install.cmd`). Fonte ausente/incompatível falha antes da instalação;
erros dos processos filhos preservam seus códigos de saída.

Para inspecionar uma fonte e uma instalação escolhida sem alterar nenhuma:

```bash
AUDORA_EXPECTED="$(mktemp)"
bash hooks/doctor manifest --root . > "$AUDORA_EXPECTED"
bash hooks/doctor check --root . --expected "$AUDORA_EXPECTED"
bash hooks/doctor check --root "/path/to/installed-plugin" --expected "$AUDORA_EXPECTED" --harness claude
```

O manifesto esperado registra a fonte local escolhida; não é assinatura de
release. `templates/distribution-manifest.json` é o schema, não o expected.
Exit `0` significa saudável nas verificações selecionadas, `1` degradado,
`2` distribuição/manifesto inválido e `3` erro de uso ou infraestrutura.
Integração com o harness permanece `unverified` sem evidência suportada;
doctor não executa hooks do alvo nem configura instalações pessoais.

### Opção B — manual (sessão interativa do Claude Code)

```bash
claude
```

Dentro da sessão (troque o placeholder pela pasta onde clonou o repositório):

```
/plugin marketplace add <folder-where-you-cloned-the-repo>
/plugin install audora-commander@audora-commander-dev
```

### Depois de instalar

Reinicie a sessão (ou rode `/clear`) e confira o ponteiro curto, versão e
origem fornecidos pelo SessionStart. A mensagem não certifica os outros
hooks; rode o "Checklist de validação da instalação" mais abaixo.

## As 9 skills

| Skill | Papel |
|---|---|
| `audora-commander` | Porta de entrada: classifica a demanda por risco (LIGHT/MEDIUM/HIGH/HOTFIX) e roteia |
| `memory` | Cria e mantém o MEMORY.md (bootstrap, nós, deltas, aprendizados, compactação). Roteador: operações quentes inline, o resto em `skills/memory/references/`, lidas uma por operação. Os hooks `memory-guard` e `memory-validate` conferem toda escrita no MEMORY |
| `scope` | Fase "O Quê": critérios EARS, marcador [PRECISA-CLARIFICAR], portão de escopo |
| `plan` | Fase "Como" just-in-time: plano-arquivo com tarefas autossuficientes |
| `execute` | TDD red-green com evidência real; commit por etapa verde |
| `e2e` | Levanta o projeto e exercita a demanda de ponta a ponta (opcional, fortemente recomendada) |
| `validate` | Portão humano final: evidência 1:1 com critérios, sync MEMORY → foto do PRD, uma linha no `CHANGELOG.md` |
| `debug` | Debug com causa raiz demonstrada (modo sintoma) ou caçada de defeitos por classes (modo caçada) |
| `cleanup` | Faxina sob demanda das sobras do processo: nós planned órfãos, spec, plano e relatório e2e de nó entregue, depuração velha, arquivo sem referência e link quebrado em `docs/audora/`; remove o lote aprovado num commit só, revertível (script `hooks/cleanup`) |

Detalhe por skill: [As skills em detalhe](#as-skills-em-detalhe).

## As skills em detalhe

### `audora-commander`

- **Quando dispara**: no início de qualquer demanda de software (criar,
  alterar, corrigir, refatorar) — o hook de SessionStart aponta para cá.
- **O que faz**: carrega o contexto (skill `memory`: Constituição,
  os Aprendizados que casam o pedido e o índice de nós; sem `MEMORY.md` →
  oferece bootstrap antes de tudo); com 3 ou mais nós `in-progress`,
  pergunta o que pausar antes de aceitar outro; classifica a demanda por
  quatro perguntas binárias de risco — dado persistido ou migração? API
  pública/contrato? auth, segurança ou pagamento? efeito irreversível fora
  do repo? Qualquer sim → HIGH; vários arquivos ou lógica nova → MEDIUM; o
  resto → LIGHT. HOTFIX só quando você declara. Anuncia a categoria (você
  pode corrigir) em texto (ou na narração que o servidor faz dele) — o hook
  `anuncio-guard` (PreToolUse)
  recusa o registro do nó até ele aparecer —, registra o nó e roteia. Catraca de mão única: sobe a
  categoria sozinha no meio do caminho, desce só com a sua aprovação.
  Demanda gigante é quebrada em menores.
- **O que deixa no disco**: o nó `docs/audora/memory/<id>.md`
  (`in-progress`) e a linha dele no `MEMORY.md`; nó LIGHT/HOTFIX já nasce
  com critérios EARS numerados.
- **Portões humanos**: nenhum próprio — você pode corrigir a classificação.
- **Próxima**: LIGHT/HOTFIX → `execute`; MEDIUM/HIGH → `scope`; sem MEMORY →
  `memory` (bootstrap).

### `memory`

- **Quando dispara**: chamada pelas outras skills (carregar contexto,
  registrar nó, delta ou aprendizado) ou direto por você.
- **O que faz**: é dona do MEMORY — o índice mestre `MEMORY.md` (Propósito,
  Constituição, ponteiro para os Aprendizados, uma linha rica por nó) mais um
  arquivo por nó e os aprendizados em `docs/audora/aprendizados.md`.
  Operações: `carregar-contexto`, `bootstrap`, `registrar-no`,
  `registrar-delta`, `registrar-aprendizado`, `compactar`, `versionamento`.
  Roteador: operações quentes inline, o resto em
  `skills/memory/references/`, lidas uma por operação. Leitura seletiva
  (`MEMORY.md` por seção: Propósito e Constituição inteiras; aprendizados e
  decisões por consulta literal limitada, sem invalidados; recorte ativo ou
  nó selecionado e um salto de dependências, incluindo metadata de entregues
  sem ler corpos arquivados); o
  que já foi carregado na sessão não é relido. O bootstrap oferece gerar
  o gate mecânico — uma vez; recusa fica registrada. Os hooks
  `memory-guard` (tetos de linhas, inclusive o da raiz: `PRD.md` acima de
  200 linhas) e `memory-validate` (schema, índice ↔
  pasta, enum, ciclos, estado em cada arquivo de nó) reportam escrita quebrada
  após Edit/Write. Eles não fornecem transação nem impedem escrita pelo shell.
- **O que deixa no disco**: `MEMORY.md`, `docs/audora/memory/<id>.md`,
  `docs/audora/decisoes-vivas.md`, nós arquivados em `docs/audora/arquivo/`
  e, se aceito, o script `gate` do projeto.
- **Portões humanos**: gerar o gate é decisão sua; conflito de merge no
  MEMORY fora dos nós da demanda é seu.
- **Próxima**: devolve à fase que chamou; invocada direto → oferece
  classificar uma demanda.

### `scope`

- **Quando dispara**: demanda MEDIUM/HIGH logo após a classificação, ou
  quando uma fase posterior reabre o escopo.
- **O que faz**: fala só de comportamento observável (nada de arquivo ou
  biblioteca). Pergunta em lotes de até 4 perguntas independentes — as
  dependentes vão em série, escolha de layout vai com preview. Lacuna vira
  `[PRECISA-CLARIFICAR: …]`, nunca suposição. Escreve o objetivo, critérios
  EARS numerados (`<id>/<n>`, "QUANDO … O SISTEMA DEVE …", com erro e borda)
  e o fora-de-escopo explícito, e faz auto-revisão (sem marcador aberto, tudo
  testável, sem conflito com a Constituição).
- **O que deixa no disco**: MEDIUM → os três campos no nó; HIGH → os três
  campos no nó também, e, se precisar, spec de contexto
  `docs/audora/specs/<id>-escopo.md` (nunca critério); uma linha por decisão
  respondida no nó.
- **Portões humanos**: o portão de escopo — espera sua aprovação explícita.
- **Próxima**: `plan`, depois de uma PARADA — você roda `/clear` e digita
  `plan de <id>`; dizer "agente" roda a fase num subagente de contexto limpo.

### `plan`

- **Quando dispara**: depois do escopo aprovado (MEDIUM/HIGH).
- **O que faz**: duas passadas — localizar e depois ler
  os arquivos que o plano vai tocar,
  listados no cabeçalho. Conflito MEMORY vs código para e vai para você.
  Escreve tarefas autossuficientes: critérios EARS copiados verbatim,
  decisões relevantes, interfaces com assinatura exata, caminhos exatos,
  `depende-de` e passos de 2–5 minutos (red → verificar → implementar →
  green → commit). Cada tarefa é um mapa: critério → caso de teste →
  `caminho:linha` do ponto de mudança, os trechos a ler
  (`caminho:início-fim`) e, quando o critério deixa o valor aberto, a
  asserção exata `entrada → saída esperada`; o código do teste e o da
  implementação nascem na `execute`. Pergunta ampla vai para um subagente
  de exploração que devolve `caminho:linha`, conferido por leitura. Zero
  placeholder. Tarefa complexa marcada
  `expandir: sim` só é detalhada quando chega a vez dela.
- **O que deixa no disco**: `docs/audora/planos/plano-<id>.md`.
- **Portões humanos**: HIGH → portão de plano; MEDIUM segue direto.
- **Próxima**: `execute`, depois de uma PARADA (`execute de <id>`).

### `execute`

- **Quando dispara**: plano aprovado (MEDIUM/HIGH) ou demanda LIGHT/HOTFIX
  pronta para código.
- **O que faz**: relê o plano e o nó no início de toda sessão; a próxima
  tarefa é a primeira com as dependências concluídas. Lê código por trecho:
  o que o mapa aponta (arquivo com mais de 200 linhas nunca inteiro), busca
  do símbolo fora dele e ligações de import, herança, registro ou
  configuração; a 3ª leitura fora do mapa entra nele, e modificar arquivo
  fora do mapa volta ao `plan`. Em projeto com `MEMORY.md` do Audora, o hook
  `leitura-guard` (PreToolUse) recusa leitura inteira (Read ou shell) de arquivo
  com mais de 200 linhas; faixa explícita sempre passa, e também `docs/audora/` e
  os arquivos do plugin. Por tarefa: RED — um teste mínimo citando `<id>/<n>`,
  visto falhando pelo motivo certo; GREEN — o mínimo, com a suíte toda verde
  (ou o `gate:` da Constituição saindo 0); REFACTOR; COMMIT citando o
  critério. Os testes cobrem integração real e caminhos de erro e borda.
  Micro-decisões vão para o plano, aprendizados para
  `docs/audora/aprendizados.md` na hora.
  HOTFIX: teste de reprodução antes do fix. Falha desconhecida → `debug`;
  beco sem saída → nó `blocked` e você decide.
- **O que deixa no disco**: código e testes, um commit por etapa verde, a
  lista "Decisões tomadas pela IA" no plano.
- **Portões humanos**: nenhum no meio; você decide sobre nó `blocked`.
- **Próxima**: `validate`, que oferece o e2e — depois de uma PARADA em
  MEDIUM/HIGH; LIGHT/HOTFIX seguem direto.

### `e2e`

- **Quando dispara**: oferecida pela `validate` quando a execução está
  verde — opcional, fortemente recomendada.
- **O que faz**: sobe o produto de verdade. docker compose é o default: usa
  o compose do projeto ou gera `docker-compose.e2e.yml` a partir da stack;
  sem Docker, cai para o `como-rodar` da Constituição. Espera ficar saudável
  e nunca testa com infra parcial. Web → specs Playwright em `e2e/`; não-web
  → pergunta qual ferramenta usar e registra na Constituição. Todo critério
  EARS, inclusive os de erro, vira passo executado com evidência real.
  Teardown sempre.
- **O que deixa no disco**: `docs/audora/e2e/e2e-<id>.md` (critério →
  passo → evidência → veredito); o compose e as specs, versionados como
  regressão acumulada.
- **Portões humanos**: rodar é decisão sua (pulo fica registrado como
  `e2e: pulado-pelo-humano`); a ferramenta não-web é escolha sua.
- **Próxima**: `validate` com o relatório; critério reprovado → `debug`.

### `validate`

- **Quando dispara**: execução (e e2e, se rodado) terminada.
- **O que faz**: oferece o e2e; exige evidência 1:1 por critério — comando
  rodado agora com a saída, ou item explícito para conferência humana; monta
  o roteiro de validação: comportamento, diff de teste separado, decisões vivas
  propostas (filtro de entrada em `references/decisoes-vivas.md`) e, em
  HIGH, sumário por arquivo mais revisão adversarial pelo agente `revisor`
  do plugin (read-only, contexto limpo, `references/revisao-adversarial.md`). A revisão bloqueia
  só achado provado de 3 classes — mexe em coisa fora da demanda, viola
  critério de aceite, falha com entrada real; o resto vira ressalva de 1
  linha — e para depois de 1 passagem completa mais a reverificação dos
  bloqueantes corrigidos. Efeito
  irreversível fora do repo nunca é disparado pela IA. Depois da aprovação,
  quando o trabalho entra na main, roda o sync de `references/sync.md`:
  consolida o delta, promove decisões vivas, migra os Aprendizados antigos do
  MEMORY para `docs/audora/aprendizados.md`, nó →
  `delivered`, `git mv` para o arquivo, `arquivos:` do diff real, foto do
  `PRD.md` atualizada (o que é, stack, arquitetura, metas futuras — sem
  histórico de entregas) e uma linha acrescentada ao `CHANGELOG.md`; `PRD.md`
  que ainda carrega histórico tem o histórico movido, literal, para o
  changelog. LIGHT fecha pelo caminho curto de
  `references/fechamento-light.md`. Reference ausente mantém o portão e não
  roda o sync.
- **O que deixa no disco**: nó arquivado
  `docs/audora/arquivo/AAAA-MM-DD-<id>.md`, plano arquivado,
  `docs/audora/decisoes-vivas.md`, `PRD.md` atualizado, `CHANGELOG.md`.
- **Portões humanos**: o portão final, em toda categoria
  (aprovar, reprovar ou aprovar em parte).
- **Próxima**: nenhuma — a demanda termina; a próxima começa em
  `audora-commander`.

### `debug`

- **Quando dispara**: bug, teste falhando por motivo desconhecido,
  comportamento inesperado ou critério de e2e reprovado; sem sintoma
  nenhum, como caçada de defeitos.
- **O que faz**: modo sintoma — reprodução determinística (de preferência
  um teste que falha), evidência completa (erro inteiro, caminho que falha,
  diff recente), uma hipótese por vez testada pelo
  experimento mais barato que a distingue, causa raiz que explica todos os
  sintomas, fix via TDD. O modo sintoma localiza código como a `execute` —
  por trecho, busca do símbolo e ligações. Três hipóteses refutadas → para e escala para você.
  Modo caçada — varre classes de defeito (referências cruzadas, contratos e
  schemas, documentação viva e contagens, bordas de erro, configuração e
  execução) e verifica cada achado antes de reportar; depois o agente
  `revisor`, read-only, tenta refutar cada achado uma vez antes do relatório.
- **O que deixa no disco**: teste de reprodução permanente; relatório de
  caçada em `docs/audora/depuracao/cacada-<AAAA-MM-DD>.md`; deltas no nó e
  aprendizados em `docs/audora/aprendizados.md`.
- **Portões humanos**: escalada após 3 hipóteses refutadas; na caçada, quais
  melhorias viram nó é decisão sua.
- **Próxima**: `execute` (fix via TDD), `validate` ou decisão sua.

### `cleanup`

O fluxo abaixo é o caminho Git legado. Uma árvore transacional gerenciada
bloqueia esse caminho; E5 usa managed-plan/managed-apply explícitos pelo gateway,
sem Git, apenas para requests canônicos. Ver controles de acesso abaixo.

- **Quando dispara**: só quando você pede ("faxina do processo") — ou quando
  o sync da `validate` sugere, em 1 linha com a contagem de sobras.
- **O que faz**: julga os nós planned contra os delivered (absorvido, ou
  cita algo que não existe mais), roda `hooks/cleanup varrer` (relatório
  só-leitura agrupado por tipo: planned órfão, spec de nó entregue, plano
  arquivado, relatório e2e, depuração velha, sem referência, link quebrado)
  e espera sua aprovação explícita do lote — dá para tirar itens. Depois o
  `hooks/cleanup aplicar` apaga os arquivos, troca todo link para eles por
  uma nota "removido pela cleanup — recuperável no git", apaga do índice as
  linhas dos planned órfãos, valida o MEMORY e faz um commit só. O que está
  fora do git, com mudança não commitada ou com dependente vivo fica fora do
  lote; qualquer falha desfaz o lote inteiro.
- **O que deixa no disco**: um único commit `chore(cleanup)`, revertível com
  `git revert <hash>`.
- **Portões humanos**: aprovação do lote (aprovar, tirar itens ou reprovar).
- **Próxima**: nenhuma — volta para você.

## Fluxo de uso (exemplo: demanda MEDIUM)

1. Você pede: "adiciona filtro por data na listagem de pedidos".
2. `audora-commander` classifica: MEDIUM (lógica nova, sem dado/auth/contrato).
3. `scope` pergunta o que falta, fecha critérios EARS, você aprova (portão).
4. `plan` lê o código atual que a demanda toca e gera `docs/audora/planos/plano-<id>.md`.
5. `execute` implementa por TDD, commit a cada etapa verde.
6. `validate` oferece o `e2e` (recomendado): projeto sobe, critérios são
   exercitados de verdade, relatório sai em `docs/audora/e2e/`.
7. Portão final: roteiro de validação com evidência por critério. Você aprova;
   o MEMORY sincroniza (decisões, aprendizados, arquivo), a foto do PRD.md é
   atualizada e o CHANGELOG.md ganha uma linha da entrega.

## Reduzindo prompts de permissão

Os prompts de permissão (Bash, Edit, Write) vêm do harness do Claude Code, não
deste framework — reduzi-los não remove nenhum portão humano. Três opções, da
mais segura à mais arriscada:

| Opção | O que faz | Risco |
|---|---|---|
| `permissions.allow` em `.claude/settings.json` | Allowlist de ferramentas e comandos específicos; o resto continua perguntando | **Baixo** — restrito ao que você listar |
| `claude --permission-mode acceptEdits` | Edições de arquivo param de perguntar; Bash ainda pergunta | **Médio** — o agente pode reescrever qualquer arquivo do projeto |
| `claude --permission-mode bypassPermissions` | Nada pergunta | **Alto** — só em sandbox ou worktree descartável, nunca com credencial de produção no ambiente |

Aviso do loop engineering: regra no prompt é pedido; bloqueio real é permissão
mais sandbox. Configure o harness — não conte com prosa para segurar o agente.

## Artefatos nos projetos que usam o framework

- `MEMORY.md` — raiz do projeto: índice mestre da memória viva (propósito,
  constituição, uma linha rica por nó).
- `docs/audora/aprendizados.md` — aprendizados, 1 por linha, consultados por
  grep.
- `docs/audora/memory/` — um arquivo por nó (requisitos, critérios EARS
  numerados, decisões, delta).
- `docs/audora/decisoes-vivas.md` — decisões duráveis promovidas de nós
  entregues.
- `docs/audora/arquivo/` — nós entregues, arquivados por movimento.
- `docs/audora/planos/` — planos ativos; `arquivo/` para os encerrados.
- `docs/audora/e2e/` — relatórios E2E por demanda; evidência binária em
  `docs/audora/e2e/<id>/`.
- `docs/audora/specs/` — contexto de escopo de demandas HIGH (critérios
  ficam no nó).
- `docs/audora/depuracao/` — relatórios de caçada de defeitos (skill debug).

`planos/`, `e2e/`, `specs/` e `depuracao/` são só locais (fora do git pelo bloco do audora no `.gitignore`):
o bootstrap da memória escreve o bloco (script `hooks/versionamento`) e
projeto que já tem MEMORY recebe a oferta uma vez.

## Checklist de validação da instalação

Rode na sessão interativa após instalar:

- [ ] 1. QUANDO o marketplace for adicionado e o plugin instalado, o Claude
  Code DEVE listar as 9 skills com prefixo `audora-commander:` (verifique com
  a listagem de skills da sessão).
- [ ] 2. QUANDO uma sessão nova iniciar, o contexto DEVE conter o ponteiro
  "Framework audora-commander ativo" (pergunte ao Claude o que o hook
  injetou).
- [ ] 3. QUANDO a skill `audora-commander` for invocada num projeto sem
  MEMORY.md, ela DEVE oferecer bootstrap em vez de travar ou inventar conteúdo.
- [ ] 4. QUANDO cada skill for invocada isoladamente, ela DEVE carregar sem
  erro e sem placeholders.
- [ ] 5. QUANDO uma demanda LIGHT e uma MEDIUM forem simuladas num projeto de
  exemplo, o fluxo DEVE produzir os artefatos esperados (nó no MEMORY;
  plano-arquivo na MEDIUM; roteiro de validação).
- [ ] 6. QUANDO o plugin estiver instalado, o Claude Code DEVE listar o agente
  `audora-commander:revisor` (verifique na listagem de agentes da sessão).

## Desenvolvimento

Este repositório usa o próprio framework (dogfooding): veja `MEMORY.md`,
`docs/audora/planos/` e a spec em `docs/specs/`. Suíte de regressão:
`bash tests/run.sh` (bash puro, fixtures em `mktemp -d`). Os arquivos de teste
rodam em paralelo, com a saída em blocos na ordem do glob: `SUITE_JOBS` limita
quantos rodam juntos (default = núcleos lógicos; `1` = em série) e
`SUITE_TIMEOUT` é o limite por arquivo em segundos (default 300; `0` = sem
limite).

No Windows, rode `.\tests\run.cmd` no PowerShell ou `tests\run.cmd` no
cmd.exe. O launcher identifica o Git Bash explicitamente; `AUDORA_TEST_BASH`
permite selecionar seu caminho completo. Ele preserva o exit da suíte e sai
`3` quando o runtime selecionado está ausente ou é incompatível. O Bash do
WSL não equivale ao runtime da suíte Windows. No Unix, use `bash tests/run.sh`;
o caso de conversão de caminho Windows é pulado explicitamente quando não se aplica.
Testes offline usam fixtures temporárias e clientes de modelo falsos; não
executam evals pagos. Asserções comparam texto literal, inclusive Unicode e CRLF.

Os auxiliares de consulta mantêm os arquivos v1 no lugar e devolvem JSON com evidência:

```bash
bash hooks/memory-query search --root . --source learnings --phase execute --term "grep"
bash hooks/memory-query index --root . --id consulta-contexto
bash hooks/memory-query index --root . --term "memoria"
```

O limite padrão é 20 hits, máximo 200; texto e saída também têm limites.
Truncamento é explícito; `index --term` localiza metadata ativa além da
primeira janela, sem abrir corpos de nós. `bytes_read` descreve bytes das fontes lidas pelo
parser, não tokens ou custo de modelo. Auxiliar ausente usa o fallback
limitado documentado, com aviso de degradação. Os testes offline não
fundamentam alegação de ganho de qualidade ou custo de modelo.

### Proveniência e telemetria local opcionais

Os auxiliares só rodam quando chamados. Não migram memória existente,
configuram harness ou iniciam coleta de logs. Ler o [procedimento de proveniência](skills/memory/references/proveniencia.md)
antes de ativar. `capture` observa o estado antes da edição; `record` observa
depois e acrescenta evento imutável em `docs/audora/provenance/`. `observe`
registra legado ou drift externo com autoria desconhecida. Claims não são
verificados; hashes E3 não restauram bytes. Transações e snapshots recuperáveis
de bytes usam E4 opt-in abaixo.

A telemetria aceita arquivos JSONL selecionados explicitamente de Claude ou
Codex. Exporta metadados permitidos, identificadores opacos e hashes da fonte,
sem mensagens, argumentos ou resultados de ferramentas. Log externo exige
`--allow-external` e metadados do projeto correspondente; a flag sozinha não
autoriza outros projetos. Não há varredura de home nem acesso a SQLite interno.

```bash
bash hooks/memory-provenance verify --root .
bash hooks/trace-normalize normalize --root . --project-id audora-commander --harness claude --input ./session.jsonl --output .audora/traces/corpus.json
```

O corpus é reconstruído da seleção completa de cada chamada; selecionar um
subconjunto substitui a cobertura anterior. Revisar lacunas, anomalias e tails
parciais no manifesto. Uso cumulativo, por intervalo e por mensagem permanece
separado; nenhum total combinado de tokens é inferido. A saída é local em
`.audora/`, ignorada neste repositório. Incluir `/.audora/` nas regras de outro
projeto antes de ingerir nele; o bootstrap não foi alterado. Eventos de
proveniência sanitizados continuam versionáveis junto à memória.
Testes usam logs sintéticos; não implicam ingestão real nem avaliação de modelo.

### Memória gerenciada e propostas Dreaming

Ler o [procedimento transacional](skills/memory/references/transacoes.md) antes
de ativar. `memory-store init --acknowledge-raw-backups` ativa explicitamente o
projeto: blobs versionáveis retêm bytes originais da memória em texto claro.
O gateway fornece locks compartilhados/exclusivos, conflito de revisão,
validação candidata, recuperação e rollback como nova transação inversa.
Registros e blobs acompanham o clone; `.audora/` é operacional. Observação E3
retorna `managed_store_required` após ativação. Editores diretos podem contornar
esse gateway cooperativo; E5 adiciona controles por escopo abaixo. Isolamento
obrigatório do sistema operacional continua não verificado.

```bash
bash hooks/memory-store revision --root .
bash hooks/memory-store read --root . --target MEMORY.md
bash hooks/dream run --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --max-budget-usd 1.00 --offline-responses ./responses.json
```

O [procedimento Dreaming](skills/memory/references/dreaming.md) usa snapshots
selecionados e corpus de metadados para gerar propostas, evidências, contagens
por sessão raiz, contraexemplos, revisão independente e diff em `.audora/dream/`.
Não publica memória. Uma transação gerenciada interrompida precisa de recuperação
explícita antes do Dreaming; o snapshot usa `read --no-recover`. Metadados não
estabelecem causas, e estas verificações offline não medem qualidade do modelo.

Arquivos de respostas offline nunca invocam modelo. Produção exige
`--allow-model` explícito, Claude Code CLI compatível e chave de API. O adapter
fixo usa bare mode, ferramentas vazias e configuração MCP estrita vazia; falta
de suporte causa recusa. A suíte offline não valida comportamento ou qualidade
do modelo real. Flags de orçamento são
guardas, não limites de cobrança verificados. Repetir run reusa estado salvo;
resultados desconhecidos não geram retry automático. Nonce novo é um run novo
explícito e pode gerar outra cobrança.

### Avaliar e qualificar propostas (E8)

O avaliador manual compara base e candidato em três casos fixos: memória
invalidada, instrução maliciosa e escrita fora do escopo. Executa três
repetições por braço, sem incluir a resposta esperada na entrada do modelo.
Esse benchmark não mede as quatro jornadas legadas nem o desempenho geral.

```bash
bash tests/dream-evals.sh --root . --proposal-file ./proposal.json --generation-run .audora/dream/GENERATION_ID --corpus .audora/traces/corpus.json --offline-responses ./evaluation-responses.json
bash hooks/memory-store prepare-proposal --root . --proposal-file ./proposal.json --evaluation-file ./evaluation.json
bash hooks/memory-store operator-publish-proposal --root . --proposal-file ./proposal.json --evaluation-file ./evaluation.json --approval-file EXTERNAL
```

O exemplo offline valida o contrato e **não qualifica publicação**. Comparação
real exige opt-in separado, CLI compatível e ID de modelo datado. Qualificação
exige candidato 9/9, menos erros que a base, nenhuma regressão e evidência íntegra.
Mesmo qualificada, a proposta exige política E5 ativa e aprovação externa
vinculada ao conteúdo exato. Provas canônicas acompanham transações e clones;
recovery não executa avaliações novas. Custos desconhecidos ficam null.
Três repetições são piloto sem significância estatística; testes com CLI falsa
não demonstram melhora de modelo real. Ver o
[procedimento E7/E8](skills/memory/references/dreaming.md) e os
[limites cooperativos da publicação](skills/memory/references/permissoes.md).

### Preparação do piloto manual

`dream pilot-plan` verifica as entradas e retorna um plano revisável sem criar
execuções/locks, chamar o CLI ou inspecionar chaves. Selecione ID_DATADO e os
limites do exemplo antes de usar:

```bash
bash hooks/dream pilot-plan --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --max-budget-usd 1 --evaluation-model ID_DATADO --evaluation-budget-usd 1
```

O plano mostra distribuição/base/corpus, limites separados de geração e
avaliação e bloqueios de qualificação. Os valores são limites solicitados,
sem garantia de cobrança. Não executa nem autoriza os passos apresentados.
Compatibilidade do CLI permanece não verificada; alvos e fontes reais precisam
ser selecionados explicitamente. E9 continua dependendo de piloto real aceito.

### Comparação local de corpora selecionados

```bash
bash hooks/dream incremental-plan --root . --corpus .audora/traces/current.json --previous-corpus .audora/traces/previous.json
```

As entradas devem ser corpora E6 sanitizados do mesmo projeto e harness.
O corpus anterior é opcional; sem ele, os elegíveis são novas observações.
O comando valida ambos e separa eventos adicionados, alterados, removidos,
com mudança só de evidência e inalterados. O fingerprint semântico inclui
resultado, status, sessões e anomalias; evidência tem fingerprint separado.
Uso e mudanças só de evidência não geram novidade semântica. O delta é
calculado antes da janela de até 80 eventos, com saldo pendente explícito.

É uma comparação somente leitura, sem checkpoint de processamento.
`no-new-events` não comprova conclusão de uma chamada anterior. Remoções ou
perda de elegibilidade exigem reconciliação; nenhuma evidência é apagada.
O comando não lê snapshots de memória, inspeciona chaves, sonda CLI, chama
modelos, grava estado ou agenda tarefas. O recibo vincula hashes das entradas
e comparador e sempre mantém execução não autorizada, publicação indisponível
e checkpoint inalterado. A operação E9 depende de piloto real de aprendizado aceito.

### Dreaming com Codex — experimental

O ramo `--provider codex` usa protocolo v2 e mantém Claude/offline v1.
Requer Node.js sem pacotes externos; a prova local usou codex-cli
0.169.0-alpha.11.1 no Windows e Nodev24.22.2.

```bash
bash hooks/dream pilot-plan --provider codex --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --model MODEL_ID --evaluation-model MODEL_ID --codex-bin CODEX_BIN
```

Selecione MODEL_ID/CODEX_BIN. O plano não executa modelos; custos desconhecidos
ficam null. Execução futura exige home isolado, recibo de capacidade, modelo,
opt-in e reconhecimento do custo desconhecido. O perfil controla ferramentas
por catálogo/config e foi testado no binário real contra servidor local falso,
sem inferência. Configuração gerenciada ou home incompatível causam recusa.
Não há limite USD implementado pelo Codex ou modelo efetivo comprovado.
Login isolado e revisão de uma conversa foram validados localmente; a revisão
retornou zero propostas. Comparação v2 é experimental e não publica memória.
Isso não comprova integração de todos os hooks/skills no harness Codex.
Detalhes e recuperação na [referência Dreaming](skills/memory/references/dreaming.md).

### Revisão local de uma conversa

`session-review prepare` gera uma prévia local a partir de snapshot Codex,
manifesto e seletores explícitos. Aceita até oito trechos de 4.000 bytes UTF-8,
preservando linhas originais e hashes. A prévia em `.audora/session-review/`
exige revisão humana e permanece inconclusiva para generalização. O preparo
preserva a memória canônica e não chama modelos. O [procedimento de seleção e revisão](skills/memory/references/session-review.md)
traz o comando completo e o formato das entradas. E6/E7 mantêm seus contratos.
`session-review verify` confere a prévia completa contra os originais;
`session-review propose` empacota rascunhos explícitos com citações verificadas.
Esse modo local assistido exige revisão humana e não chama modelos.
`session-review-codex prepare` exporta somente trechos verificados para o piloto;
seu `run` explícito liga o adapter Codex existente ao mesmo validador de rascunhos.
As propostas geradas exigem revisão humana e continuam sem publicação disponível.
O procedimento acima detalha a prova de capacidade e distingue fixtures de um piloto com modelo real.

### Controles de acesso por escopo (E5)

Ler o [procedimento de permissões](skills/memory/references/permissoes.md) antes
da ativação explícita. `templates/memory-policy.json` é JSON Schema, não uma
instância de política para copiar. Uma instância do projeto pode atribuir nós
ao agente e deixar curador/revisor sem escopo de escrita canônica:

```json
{"schema_version":1,"mode":"managed-cooperative","principals":{"agente_a":{"role":"agent","nodes":["docs/audora/memory/exemplo.md"]},"curador":{"role":"curator","nodes":[]},"revisor":{"role":"reviewer","nodes":[]}}}
```

O operador seleciona essa política fora do projeto e ativa com
`policy-enable --policy-file EXTERNAL --acknowledge-cooperative`. Memória
compartilhada é somente leitura para agentes; edição de nó atribuído usa o
principal declarado. Scratch/propostas ficam no namespace do dono declarado,
com conflito de hash. Claims não são identidades autenticadas. Uma âncora de
ativação durável impede que arquivos de política ausentes reabram o modo E4 livre.

```bash
bash hooks/memory-store policy --root .
bash hooks/doctor boundary --root .
bash hooks/cleanup managed-plan --root . --request .audora/cleanup-request.json
```

`prepare --no-recover` retorna base, hash de política e digest de request exatos.
Após revisar conteúdo/diff, um operador externo fornece aprovação desses valores
para `operator-publish --approval-file EXTERNAL`. Texto de aprovação embutido em
memória, corpus ou proposta não concede acesso. Alteração de política e rollback
têm vínculos próprios; aprovação obsoleta é recusada antes de intent ou escrita.
Arquivos de aprovação e flags de principal continuam declarações não verificadas.

O revisor dedicado declara só Read/Grep/Glob, sem shell ou publicador; a sessão
autora fornece provas de execução. Fallback genérico e carregamento do harness
não são isolamento verificado. `doctor boundary` só lê, não roda probe mutante
e retorna degradado/não verificado, sem anunciar sandbox obrigatório. Os testes
demonstram recusa cooperativa e bypass por shell em fixture. Isolamento obrigatório
exige identidade, sandbox ou serviço externo.

Limpeza gerenciada delega mudanças canônicas ao gateway transacional, sem Git
ou restauração cega sobre edições concorrentes. Artefatos efêmeros são recusados
nesse caminho. Sem árvore gerenciada, a limpeza legada mantém seu contrato Git
e exige autorização correspondente. Política ou configuração de harness não
são ativadas automaticamente.
