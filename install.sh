#!/usr/bin/env bash
# Instalador do plugin audora-commander a partir de uma cópia local deste
# repositório (clonado ou baixado). Requer a Claude Code CLI (comando
# `claude`) já instalada.
#
# Uso: ./install.sh [--verify-path <raiz-instalada>], ou install.cmd no Windows.
# Verificação é estrutural; não comprova a integração dos hooks com o harness.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
MARKETPLACE="audora-commander-dev"
PLUGIN="audora-commander@${MARKETPLACE}"

AUDORA_VERIFY_PATH=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --verify-path)
            if [ "$#" -lt 2 ] || [ -z "$2" ] || [[ "$2" == --* ]] || [ -n "$AUDORA_VERIFY_PATH" ]; then
                echo 'Uso: install.sh [--verify-path <raiz-instalada>]' >&2
                exit 3
            fi
            AUDORA_VERIFY_PATH="$2"; shift 2 ;;
        *) echo 'Uso: install.sh [--verify-path <raiz-instalada>]' >&2; exit 3 ;;
    esac
done

if [ ! -f "${SCRIPT_DIR}/.claude-plugin/plugin.json" ]; then
    echo "Erro: não achei .claude-plugin/plugin.json ao lado deste script." >&2
    echo "Rode install.sh de dentro da pasta onde o repo audora-commander foi clonado." >&2
    exit 2
fi

if [ ! -f "${SCRIPT_DIR}/hooks/doctor" ]; then
    echo 'Erro: fonte incompleta, hooks/doctor ausente.' >&2
    exit 2
fi
# Arquivos operacionais fora do inventário, sem remoção recursiva no cleanup.
AUDORA_INSTALL_TEMP="$(mktemp -d -t audora-install.XXXXXXXX)" || exit 3
cleanup_install() {
    rm -f -- "$AUDORA_INSTALL_TEMP/expected.json" "$AUDORA_INSTALL_TEMP/check.json" || echo 'Aviso: não foi possível remover os arquivos temporários da verificação.' >&2
    rmdir -- "$AUDORA_INSTALL_TEMP" 2>/dev/null || true
}
trap cleanup_install EXIT
AUDORA_INSTALL_TEMP_PHYSICAL="$(cd "$AUDORA_INSTALL_TEMP" && pwd -P)" || exit 3
case "$AUDORA_INSTALL_TEMP_PHYSICAL/" in
    "$SCRIPT_DIR/.claude-plugin/"*|"$SCRIPT_DIR/agents/"*|"$SCRIPT_DIR/hooks/"*|"$SCRIPT_DIR/skills/"*|"$SCRIPT_DIR/templates/"*)
        echo 'Erro: TMPDIR deve ficar fora das superfícies inventariadas.' >&2
        exit 3 ;;
esac
if bash "${SCRIPT_DIR}/hooks/doctor" manifest --root "$SCRIPT_DIR" > "$AUDORA_INSTALL_TEMP/expected.json"; then :; else
    AUDORA_INSTALL_EXIT=$?; cat "$AUDORA_INSTALL_TEMP/expected.json" >&2; exit "$AUDORA_INSTALL_EXIT"
fi
if bash "${SCRIPT_DIR}/hooks/doctor" check --root "$SCRIPT_DIR" --expected "$AUDORA_INSTALL_TEMP/expected.json" --harness none > "$AUDORA_INSTALL_TEMP/check.json"; then :; else
    AUDORA_INSTALL_EXIT=$?; cat "$AUDORA_INSTALL_TEMP/check.json" >&2; exit "$AUDORA_INSTALL_EXIT"
fi

if ! command -v claude >/dev/null 2>&1; then
    echo "Erro: comando 'claude' (Claude Code CLI) não encontrado no PATH." >&2
    echo "Instale a Claude Code CLI antes de rodar este script." >&2
    exit 3
fi

echo "Adicionando marketplace local (${SCRIPT_DIR})..."
claude plugin marketplace add "${SCRIPT_DIR}"

echo "Instalando plugin ${PLUGIN}..."
claude plugin install "${PLUGIN}"

if [ -n "$AUDORA_VERIFY_PATH" ]; then
    if bash "${SCRIPT_DIR}/hooks/doctor" check --root "$AUDORA_VERIFY_PATH" --expected "$AUDORA_INSTALL_TEMP/expected.json" --harness none > "$AUDORA_INSTALL_TEMP/check.json"; then
        echo 'Integridade estrutural do destino verificada.'
    else
        AUDORA_INSTALL_EXIT=$?; cat "$AUDORA_INSTALL_TEMP/check.json" >&2; exit "$AUDORA_INSTALL_EXIT"
    fi
else
    echo 'CLI concluiu. Integridade do destino não verificada; use --verify-path <raiz-instalada>.'
fi
echo 'Integração com o harness não verificada. Rode o checklist de validação da instalação do README.md.'
