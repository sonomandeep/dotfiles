#!/bin/bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
VITE_BIN="$HOME/.local/share/vite-plus/bin"
DEBUGGER_DIR="$HOME/.local/share/helix/typescript/js-debug"

source "$ROOT/scripts/log.sh"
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
    echo "Dry run. No configuration writes, installs or downloads."

    log_section "Homebrew"
    log_status Check "Apple Command Line Tools and Homebrew"
    log_status Install "Any missing Brewfile packages"

    log_section "Vite+"
    if [[ -s "$HOME/.config/vite-plus/config.json" ]]; then
        log_status Keep "Existing Node.js and pnpm preferences"
    else
        log_status "Set up" "Node.js LTS and pnpm"
    fi
    vite_tools preview

    log_section "Configuration"
    if debugger_ok "$DEBUGGER_DIR"; then
        log_status OK "Microsoft js-debug $JS_DEBUG_VERSION"
    else
        log_status Install "Microsoft js-debug $JS_DEBUG_VERSION"
    fi
    log_status Include "Shared Git defaults if missing"
    config_links preview
    log_status Update "Helix language settings if needed"
    log_status Backups "$HOME/.local/state/dotfiles/backups/ (for conflicts)"

    log_section "Login shell"
    log_status "Set up" "Fish as the login shell if needed"
    if ! path_exists "$HOME/.hushlogin"; then
        log_status Create "$HOME/.hushlogin to hide login notices"
    fi
}

install_dotfiles() {
    [[ $EUID -ne 0 ]] || die "Run as your normal user."
    WORK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles.XXXXXXXX")
    readonly WORK_DIR
    trap 'rm -rf -- "$WORK_DIR"' EXIT
    BACKUP_DIR="$HOME/.local/state/dotfiles/backups/$(date +%Y%m%d-%H%M%S)-$$"

    echo "Installing macOS dotfiles"
    log_section "Homebrew"
    setup_homebrew
    log_section "Vite+"
    setup_vite_plus

    log_section "Configuration"
    umask 077
    setup_debugger
    setup_git
    config_links install
    setup_languages
    if [[ -d "$BACKUP_DIR" ]]; then log_status Backups "$BACKUP_DIR"; fi

    log_section "Login shell"
    setup_login_shell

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
