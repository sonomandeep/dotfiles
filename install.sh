#!/bin/bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
VITE_BIN="$HOME/.local/share/vite-plus/bin"
DEBUGGER_DIR="$HOME/.local/share/helix/typescript/js-debug"

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

source "$ROOT/scripts/links.sh"
source "$ROOT/scripts/homebrew.sh"
source "$ROOT/scripts/vite-plus.sh"
source "$ROOT/scripts/helix.sh"
source "$ROOT/scripts/shell.sh"
source "$ROOT/scripts/verify.sh"

preflight() {
    [[ $(uname -s) == Darwin ]] || die "This installer targets macOS."
    [[ "$HOME" == /* && "$HOME" != / ]] || die "Set HOME to your account directory."
    if [[ ${XDG_CONFIG_HOME:-$HOME/.config} != "$HOME/.config" ||
          ${XDG_DATA_HOME:-$HOME/.local/share} != "$HOME/.local/share" ]]; then
        die "This setup expects the default config and data directories."
    fi
    cd "$ROOT"
    check_sources
}

preview() {
    echo "Preview only. No configuration writes, installs or downloads."
    echo "Check Apple developer tools and Homebrew, then install missing Brewfile entries."
    echo "Configure Vite+ with Node LTS and pnpm on first use."
    vite_tools preview
    debugger_ok "$DEBUGGER_DIR" || echo "Install verified js-debug $JS_DEBUG_VERSION"
    config_links preview
    echo "Set up Helix, include shared Git defaults and make Fish the login shell."
    echo "Back up conflicts under ~/.local/state/dotfiles/backups/ and hide login notices."
}

install_dotfiles() {
    [[ $EUID -ne 0 ]] || die "Run as your normal user."
    WORK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles.XXXXXXXX")
    readonly WORK_DIR
    trap 'rm -rf -- "$WORK_DIR"' EXIT
    BACKUP_DIR="$HOME/.local/state/dotfiles/backups/$(date +%Y%m%d-%H%M%S)-$$"

    setup_homebrew
    setup_vite_plus
    umask 077
    setup_debugger
    setup_git
    config_links install
    setup_languages
    setup_login_shell

    if [[ -d "$BACKUP_DIR" ]]; then echo "Backup: $BACKUP_DIR"; fi
    check_environment
    echo "Open a fresh terminal to use the new configuration."
}

main() {
    local usage="./install.sh [--dry-run | --check | --help]"
    [[ $# -le 1 ]] || die "Use $usage"
    case "${1:-}" in
        --help|-h) echo "Usage: $usage" ;;
        --dry-run) preflight; preview ;;
        --check)   preflight; check_environment ;;
        '')        preflight; install_dotfiles ;;
        *)         die "Unknown option. See ./install.sh --help." ;;
    esac
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
