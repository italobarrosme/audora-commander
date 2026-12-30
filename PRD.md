# PRD — audora-commander

> Última atualização: 2026-12-30

## O que é e para que serve

Framework de desenvolvimento assistido por IA, distribuído como plugin de
Claude Code, com procedimentos em plugin nativo Codex e adaptador experimental
de Dreaming para Codex. Público:
dev solo ou time pequeno em projetos web/mobile/api. Princípios: MEMORY vivo,
planejamento just-in-time, separação O Quê/Como, processo proporcional ao risco
e execução pela IA com decisões humanas. A versão do plugin é 0.17.0.

## Stack

- Markdown para skills, templates e memória; JSON para contratos e manifests.
- Bash com Perl core, awk/sed/grep do Git for Windows; sem dependência de jq.
- Node.js sem pacotes externos somente no adaptador Codex.
- Suíte bash em tests/run.sh, com wrapper Windows tests/run.cmd. Fixtures
  isoladas e asserções literais. Arquivos paralelos por SUITE_JOBS, timeout
  por SUITE_TIMEOUT (default300s; zero desliga), saída ordenada e exit real.
- Evals de comportamento Claude manuais/pagos, fora da suíte automática.
  Snapshot de conteúdo/tipo/modo confere isolamento sem restaurar alterações.

## Arquitetura

Nove skills: audora-commander, memory, scope, plan, execute, e2e, validate,
debug e cleanup. Cada SKILL/reference tem até250linhas; consultas seletivas
preservam contexto. Não há migração, instalação ou agendamento automáticos.

- audora-commander classifica LIGHT/MEDIUM/HIGH/HOTFIX pelo risco, anuncia o
  motivo e encaminha à fase. MEMORY ausente oferece bootstrap; não inventa base.
- memory mantém memory-schema1: índice mestre MEMORY.md, nós com frontmatter
  e critérios EARS em docs/audora/memory/, arquivo de entregas em arquivo/,
  aprendizados e decisões duráveis em documentos próprios. Escrita de nó
  precede a linha do índice; arquivamento preserva critérios e ressalvas.
- Consulta por hooks/memory-query: índice ativo, dependências de um salto e
  busca literal em aprendizados/decisões, excluindo invalidados. Saída limitada
  a20hits,2048caracteres por texto e64KiB; truncamento é explícito.
- scope define objetivo, critérios numerados e fora-de-escopo; lacuna fica
  marcada. plan salva mapa do código lido, interfaces, dependências e asserções.
- execute implementa red-green com evidência real. Localiza símbolo e lê por
  trecho; alterar arquivo fora do mapa requer replanejamento. Git exige a
  autorização aplicável na sessão.
- e2e exercita o sistema em execução e registra evidência por critério.
  validate apresenta resultado, diff dos testes, decisões e revisão HIGH;
  após aceite/commit sincroniza MEMORY → PRD/CHANGELOG e arquiva o nó.
- debug exige reprodução e causa demonstrada antes da correção. A revisão
  adversarial tem uma passagem completa e no máximo uma reverificação restrita.
- cleanup preserva evidências e arquivos usados. Planejamento só lê; aplicação
  legada exige lote/Git autorizados. Com store ativo, usa o gateway gerenciado,
  aprovação externa e CAS, sem restauração Git cega. Limpeza permanece opt-in.

As referências frias da memory cobrem bootstrap, compactação, consulta,
proveniência, transações, permissões, Dreaming e revisão local de conversa.
A carga medida do percurso MEDIUM é BASE57787/FULL67062bytes; tetos58000/67100.

## Distribuição, memória e guardrails

- hooks/doctor inventaria artefatos, detecta drift/ausência/extras e separa
  integridade de capacidade comprovada do harness. Instaladores preservam
  falhas e só verificam destino explicitamente selecionado.
- SessionStart injeta ponteiro curto, origem/versão disponíveis e estado não
  verificado; não carrega o framework completo ou executa doctor.
- memory-guard limita índice~300linhas, nó~100 e PRD200. memory-validate confere
  seções, estados, índice/pasta, dependências e ciclos. anuncio-guard protege
  a abertura de nó. leitura-guard recusa leitura inteira de arquivo com mais de
  200 linhas em projeto com Audora, no Claude e no Codex (que exige confiar no
  hook em /hooks); faixa explícita passa. Falha de hook não é alegação de
  isolamento obrigatório.
- hooks/memory-provenance registra observações/hash e identidade disponível,
  preservando unknown sem inventar autoria histórica. Ativação é explícita.
- hooks/memory-store fornece gateway cooperativo com revisão/CAS, journal,
  recuperação, rollback e política por escopo. Publicação exige aprovação
  externa vinculada à base, política e conteúdo exatos. Âncora durável impede
  reabertura silenciosa quando arquivos de política desaparecem.
- Scratch/propostas usam namespace do principal declarado. Principal/aprovação
  são claims, não identidades autenticadas; sandbox externo não foi comprovado.
- Memória canônica é versionável. /.audora/ guarda dados operacionais ignorados;
  specs, planos, e2e e depuração ficam locais e são citados como local: caminho.

## Dreaming e evidência de conversa

- hooks/trace-normalize ingere somente logs selecionados por projeto. Exporta
  metadados/hashes, com cobertura e desconhecidos explícitos; não texto bruto,
  soma indevida de contadores cumulativos ou raízes inventadas.
- hooks/dream gera propostas E7 com evidências, prevalência, contraexemplos,
  base/diff e revisão independente. Proposta não publica memória.
- E8 compara três casos independentes, dois braços e três repetições. Separa
  falha comportamental/infraestrutura e mantém custo desconhecido como null.
  Provas, avaliação qualificada e aprovação exata precedem publicação v1.
- Codex usa protocolo v2 e perfil sem ferramentas comprovado no binário local
  contra provedor fictício. Login isolado e revisão real de uma conversa foram
  validados, sem propostas. Custo e modelo efetivo seguem desconhecidos;
  comparação é experimental e publicação Codex indisponível. A entrada nativa
  de procedimentos não representa integração completa dos hooks/permissões.
- session-review prepara até8trechos explícitos,4000bytes cada/32000totais,
  ligados ao snapshot, manifesto, linhas e hashes. Prévia local inconclusiva,
  revisão humana obrigatória e sem inferência/publicação ou alteração canônica.
- Piloto manual prepara plano vinculado sem executar modelo. Conversa única
  não demonstra recorrência. Operação contínua E9 depende de piloto real aceito.

Fronteiras de fase e override humano seguem templates/bloco-fechamento-template.md.
O curador não dispõe de ferramentas; o revisor só lê/busca, sem shell ou
publicador. Fallback genérico é limitado por instrução, sem isolamento verificado.
Documentos de referência: docs/fundamentos.md e a spec de design do projeto.

## Metas futuras de implementação

1. Futuro: porte multi-harness, marketplace público.
2. Candidato a nó: acabamento da PARADA (`contexto-por-fase`) — pontuação
   única, recusa de retomada imprimindo o bloco bloqueado, folga na carga BASE.
3. Candidato a nó: ressalvas da revisão adversarial do `corte-sem-uso`.
   - Guardas de ausência deixam passar variações ("loop engine", "nove
     skills", tabela com espaço extra, bullet `**loop:**`).
   - `hooks/gate` compara contra HEAD: depois do commit não prova
     `gate-asserts:` nem teste apagado.
4. Candidato a nó: ressalvas do `plano-mapa`.
   - /4 e /8 só têm guarda de texto; custo da execute +3,7%
     (n=1) — medir numa demanda maior.
5. Candidato a nó: observações do `evals-comportamento` (achado restante:
   `retomada-execute`): mutação `scope-lei-de-ferro` sem efeito em 1 run
   (`--runs 3`); `test-evals*.sh` ~400 s acima do `SUITE_TIMEOUT` padrão.
6. Candidato a nó: ressalvas do `gitignore-padrao` aceitas no portão.
   - `.gitignore` fica modificado no disco quando o commit do `--remover` falha.
   - Lote à mão com `docs/audora/./decisoes-vivas.md` escapa do `protegido`.
   - Nó discarded não arquivado deixa plano/e2e sempre em `## mantido`.
   - Contrato do skill-cleanup/11 no nó arquivado ficou desatualizado.
   - `contar` inclui sobras locais: quase todo sync sugere a cleanup.
   - `local:` só na forma exata; `checar` não sonda nó específico.
   - `--remover` leva edições não staged do `.gitignore`.
   - /11 aceita `não-automatizável`; "nunca no `git add`" só em texto.
   - Teto de carga quase cheio: BASE 57787/58000, FULL 67062/67100.
7. Candidato a nó: ressalvas do dreaming-avaliado aceitas no portão.
   - Relatório captura manifesto inicial sem comparação final; publicação
     fresh exige distribuição atual idêntica à prova.
8. Candidato a nó: ressalvas do dreaming-codex aceitas no portão.
   - pilot-plan ainda vincula runners v1; comparador executável vincula Codex.
9. Release local 0.17.0: pacote limpo e instalação nas duas CLIs; Codex usa
   entrada com namespace e procedimentos sob demanda. No Codex só a
   leitura-guard foi portada.
10. Futuro: piloto com modelo validado, qualificação/publicação Codex e E9
    incremental. Instalação, dados, credenciais e custos exigem operação explícita.
11. Candidato a nó: ressalvas do `guarda-leitura` aceitas no portão.
   - Trava é guia: fatias, `cat < arquivo`, `cat *.ts` e script passam.
   - No Codex só o bloqueio foi provado; economia não medida.
   - Testes do Dreaming com prazo curto falham sob carga e derrubam o gate.
   - Release 0.18.0 para a trava chegar aos plugins instalados.
