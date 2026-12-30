# Audora Commander 0.18.0

Release local de 2026-12-30. Acrescenta a trava de leitura às melhorias já
entregues na 0.17.0.

## Novo nesta versão

- Hook leitura-guard: em projeto com Audora, recusa leitura inteira de arquivo
  com mais de 200 linhas, pela ferramenta de leitura ou pelo shell. Faixa
  explícita, filtro, docs/audora e arquivos do plugin passam.
- No Codex o hook só roda depois que você confiar nele em /hooks.

## Incluído

- Consulta seletiva da memória e verificação da distribuição.
- Proveniência, transações e permissões cooperativas disponíveis por opt-in.
- Telemetria sanitizada, propostas Dreaming e avaliação separada da publicação.
- Executor experimental Codex e revisão citada de trechos de uma conversa.
- Comparação incremental local de corpora, sem chamadas a modelos.
- Plugin Claude Code com suas skills/agentes/hooks e plugin Codex procedures-only com a trava de leitura.

## Instalação local desta release

O pacote contém um marketplace local para cada CLI e um diretório limpo
plugins/audora-commander, com os mesmos artefatos de produto nas duas instalações.
O manifesto de release lista cada arquivo e SHA256; os três runners E8 são
incluídos explicitamente, sem a suíte inteira de desenvolvimento.

Somente superfícies de produto aprovadas são empacotadas. Memória do workspace,
.audora, auth, logs, bancos, configurações pessoais e dados de piloto ficam fora.
Não instalar o diretório bruto de desenvolvimento que contenha esses dados.
Os scripts install.sh/install.cmd se destinam à cópia limpa do plugin; para o
marketplace desta release, usar os comandos CLI registrados no relatório de instalação.

## Limites

O Codex carrega a entrada em codex-skills/audora-commander e lê os procedimentos
canônicos sob demanda. Seu manifesto declara só o hook leitura-guard, para não carregar
automaticamente os hooks no formato Claude que também existem no pacote.
O doctor original continua conservador sobre integração completa de harness;
os arquivos adicionais Codex têm seus hashes no manifesto da release.

SessionStart, guards de memória automáticos e equivalência de permissões não estão portados
para Codex. Procedimentos manuais não constituem enforcement. A trava de leitura é guia, não
muro: fatias, redirecionamento e scripts ainda leem o arquivo inteiro. Skills pessoais
anteriores não são sobrescritas por esta instalação de plugin com namespace.

A E9 operacional e a prova de aprendizado útil continuam pendentes. O piloto
de uma conversa retornou zero propostas e não demonstra recorrência. Esta
release não ativa memória transacional, política, modelos ou agendamento.
