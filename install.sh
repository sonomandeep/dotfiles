#!/bin/bash
# Works with the macOS system Bash. Run from a local checkout.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
VP_BIN="$HOME/.local/share/vite-plus/bin"
HX_DATA="$HOME/.local/share/helix/typescript"
WORK=
BACKUP=
PROBLEMS=0

info() { printf '%s\n' "$*"; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
problem() { printf 'Check failed: %s\n' "$*" >&2; PROBLEMS=$((PROBLEMS + 1)); }
cleanup() {
    if [[ -n "$WORK" && -d "$WORK" ]]; then rm -rf -- "$WORK"; fi
}

source "$ROOT/scripts/homebrew.sh"
source "$ROOT/scripts/shell.sh"
source "$ROOT/scripts/vite-plus.sh"
source "$ROOT/scripts/helix.sh"

# Link only named files. Never mirror a whole application or account directory.
each_link() {
    local handler=$1 rel
    for rel in fish/config.fish fish/conf.d/{editor,go,homebrew,starship,vite-plus,zoxide}.fish \
        ghostty/config.ghostty helix/config.toml helix/themes/ayu_transparent.toml tmux/tmux.conf; do
        "$handler" "$ROOT/config/$rel" "$HOME/.config/$rel"
    done
    for rel in js-dap.mjs messages.mjs ts-lsp.mjs web-format.mjs; do
        "$handler" "$ROOT/lib/helix/typescript/$rel" "$HX_DATA/$rel"
    done
}

linked() {
    [[ -L "$2" && $(readlink "$2") == "$1" && -f "$1" ]]
}

check_source() {
    [[ -f "$1" && ! -L "$1" ]] || die "Expected a regular file at $1."
}

backup_existing() {
    local dest=$1 saved
    [[ "$dest" == "$HOME/"* ]] || die "Unexpected backup path."
    if [[ ! -e "$dest" && ! -L "$dest" ]]; then return 0; fi
    saved="$BACKUP/${dest#"$HOME"/}"
    [[ ! -e "$saved" && ! -L "$saved" ]] || die "Backup path already exists: $saved"
    mkdir -p "$(dirname "$saved")"
    mv "$dest" "$saved"
    info "Backed up $dest"
}

install_link() {
    if linked "$1" "$2"; then return 0; fi
    mkdir -p "$(dirname "$2")"
    backup_existing "$2"
    ln -s "$1" "$2"
}

preview_link() {
    if linked "$1" "$2"; then
        info "Keep $2"
    elif [[ -e "$2" || -L "$2" ]]; then
        info "Back up and link $2"
    else
        info "Link $2"
    fi
}

check_link() {
    if ! linked "$1" "$2"; then problem "Link $2"; fi
}

preview() {
    info "Preview only. No configuration writes, installs or downloads."
    info "Check Apple developer tools and Homebrew, then install missing Brewfile entries."
    info "Configure Vite+ with Node LTS and pnpm on first use."
    local entry
    for entry in "${VP_TOOLS[@]}"; do
        if [[ ! -x "$VP_BIN/${entry##*:}" ]]; then info "Install ${entry%:*}"; fi
    done
    if ! debugger_ok "$HX_DATA/js-debug"; then info "Install verified js-debug $JS_DEBUG_VERSION"; fi
    each_link preview_link
    info "Render Helix languages and include the shared Git defaults."
    info "Keep conflicts in ~/.local/state/dotfiles/backups, register Fish and hide login notices."
}

check_environment() {
    local name report language
    PROBLEMS=0
    export PATH="$VP_BIN:/opt/homebrew/bin:/usr/local/bin:$PATH"
    if ! HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file="$ROOT/Brewfile" --no-upgrade; then
        problem "Homebrew bundle"
    fi
    for name in fish starship tmux git gh lazygit go gopls goimports dlv golangci-lint golangci-lint-langserver \
        rg fd fzf bat eza zoxide shellcheck tombi vp node npm pnpm tsc oxlint oxfmt hx; do
        command -v "$name" >/dev/null || problem "Missing $name"
    done
    for name in node pnpm tsc oxlint oxfmt; do
        [[ -x "$VP_BIN/$name" ]] || problem "Missing Vite+ command $name"
    done
    [[ -r "$HOME/.config/vite-plus/env.fish" ]] || problem "Vite+ Fish environment"
    [[ -f "$HOME/.hushlogin" ]] || problem "Login notices"
    [[ $(login_shell) == "$(command -v fish)" ]] || problem "Fish login shell"
    git_included || problem "Shared Git config"
    each_link check_link
    debugger_ok "$HX_DATA/js-debug" || problem "Microsoft debugger"
    render_languages | cmp -s - "$HOME/.config/helix/languages.toml" || problem "Helix languages.toml"
    if command -v hx >/dev/null; then
        for language in go typescript tsx javascript jsx html css astro json jsonc yaml toml dockerfile bash; do
            if ! report=$(hx --health "$language" 2>&1) ||
                grep -Eiq 'not found|failed to (parse|load)|^(Tree-sitter parser|Highlight queries):.*✘' <<< "$report"; then
                problem "hx --health $language"
            fi
        done
    fi
    if ((PROBLEMS)); then info "$PROBLEMS checks need attention."; return 1; fi
    info "All environment checks passed."
}

main() {
    [[ $# -le 1 ]] || die "Use ./install.sh [--dry-run | --check | --help]"
    case "${1:-}" in
        --help|-h) info "Usage: ./install.sh [--dry-run | --check | --help]"; return 0 ;;
        --dry-run|--check|'') ;;
        *) die "Unknown option. See ./install.sh --help." ;;
    esac
    [[ $(uname -s) == Darwin ]] || die "This installer targets macOS."
    [[ "$HOME" == /* && "$HOME" != / ]] || die "Set HOME to your account directory."
    [[ ${XDG_CONFIG_HOME:-$HOME/.config} == "$HOME/.config" &&
       ${XDG_DATA_HOME:-$HOME/.local/share} == "$HOME/.local/share" ]] ||
        die "This setup expects the default config and data directories."
    cd "$ROOT"
    each_link check_source
    check_source "$ROOT/config/helix/languages.toml.in"
    check_source "$ROOT/config/git/config"
    check_source "$ROOT/Brewfile"
    case "${1:-}" in
        --dry-run) preview; return 0 ;;
        --check) check_environment; return 0 ;;
    esac
    [[ $EUID -ne 0 ]] || die "Run as your normal user."
    WORK=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles.XXXXXXXX")
    trap cleanup EXIT
    BACKUP="$HOME/.local/state/dotfiles/backups/$(date +%Y%m%d-%H%M%S)-$$"
    prepare_homebrew
    setup_vite_plus
    umask 077
    setup_debugger
    setup_git
    each_link install_link
    setup_languages
    setup_login_shell
    if [[ -d "$BACKUP" ]]; then info "Backup: $BACKUP"; fi
    check_environment
    info "Open a fresh terminal to use the new configuration."
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
