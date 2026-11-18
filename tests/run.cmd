@echo off
setlocal
REM Launcher Windows. Unix continua usando bash tests/run.sh.
REM Runtime e caminho da suite sao dados; nunca delegar ao bash/WSL sem probe.
set "AUDORA_SUITE_DIR=%~dp0"
set "AUDORA_SUITE_BASH="
if defined AUDORA_TEST_BASH goto override

call :probe "C:\Program Files\Git\bin\bash.exe"
if defined AUDORA_SUITE_BASH goto run
call :probe "C:\Program Files (x86)\Git\bin\bash.exe"
if defined AUDORA_SUITE_BASH goto run
for /f "delims=" %%B in ('where bash.exe 2^>nul') do if not defined AUDORA_SUITE_BASH call :probe "%%B"
goto run

:override
call :probe "%AUDORA_TEST_BASH%"

:run
if not defined AUDORA_SUITE_BASH goto invalid
call "%AUDORA_SUITE_BASH%" --noprofile --norc "%AUDORA_SUITE_DIR%run.sh"
exit /b %ERRORLEVEL%

:invalid
echo run.cmd: Git Bash ausente ou incompativel. Defina AUDORA_TEST_BASH com o caminho do Git Bash. >&2
exit /b 3

:probe
set "AUDORA_SUITE_CANDIDATE=%~1"
if not exist "%AUDORA_SUITE_CANDIDATE%" exit /b 0
if not defined TEMP exit /b 0
set "AUDORA_SUITE_PROBE=%TEMP%\audora-suite-probe-%RANDOM%-%RANDOM%.tmp"
set "AUDORA_SUITE_KIND="
call "%AUDORA_SUITE_CANDIDATE%" --noprofile --norc -c "case $(uname -s) in MINGW*|MSYS*) command -v cygpath >/dev/null || exit 3; echo AUDORA_GIT_BASH;; *) exit 3;; esac" >"%AUDORA_SUITE_PROBE%" 2>nul
set "AUDORA_SUITE_PROBE_EXIT=%ERRORLEVEL%"
if exist "%AUDORA_SUITE_PROBE%" set /p AUDORA_SUITE_KIND=<"%AUDORA_SUITE_PROBE%"
del /q "%AUDORA_SUITE_PROBE%" >nul 2>nul
if not "%AUDORA_SUITE_PROBE_EXIT%"=="0" exit /b 0
if not "%AUDORA_SUITE_KIND%"=="AUDORA_GIT_BASH" exit /b 0
set "AUDORA_SUITE_BASH=%AUDORA_SUITE_CANDIDATE%"
exit /b 0
