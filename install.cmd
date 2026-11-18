: << 'CMDBLOCK'
@echo off
REM Wrapper polyglot multiplataforma do instalador do audora-commander.
REM No Windows: cmd.exe roda a parte batch, que acha e chama o bash.
REM No Unix: o shell interpreta este arquivo como script (: e no-op no bash).
REM
REM Uso: install.cmd [--verify-path raiz] (equivalente a install.sh)

setlocal
set "SCRIPT_DIR=%~dp0"
set "AUDORA_INSTALL_BASH="
if exist "C:\Program Files\Git\bin\bash.exe" set "AUDORA_INSTALL_BASH=C:\Program Files\Git\bin\bash.exe"
if not defined AUDORA_INSTALL_BASH if exist "C:\Program Files (x86)\Git\bin\bash.exe" set "AUDORA_INSTALL_BASH=C:\Program Files (x86)\Git\bin\bash.exe"
if not defined AUDORA_INSTALL_BASH (where bash >nul 2>nul && set "AUDORA_INSTALL_BASH=bash")
if defined AUDORA_INSTALL_BASH goto run
echo Nao encontrei o Git Bash nem o bash no PATH. >&2
echo Instale o Git for Windows (inclui bash) e rode install.cmd de novo: >&2
echo https://git-scm.com/download/win >&2
exit /b 3
:run
REM A chamada e o exit ficam fora de blocos para preservar o ERRORLEVEL real.
"%AUDORA_INSTALL_BASH%" "%SCRIPT_DIR%install.sh" %*
exit /b %ERRORLEVEL%
CMDBLOCK

# Unix: delega para o instalador bash real
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec bash "${SCRIPT_DIR}/install.sh" "$@"
