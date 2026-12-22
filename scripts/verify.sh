# shellcheck shell=bash
problem() {
    printf 'Check failed: %s\n' "$*" >&2
    PROBLEMS=$((PROBLEMS + 1))
}

check_tools() {
    local name
    HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file="$ROOT/Brewfile" --no-upgrade ||
        problem "Homebrew bundle"
    for name in fish starship tmux git gh lazygit rg fd fzf bat eza zoxide shellcheck tombi \
                go gopls goimports dlv golangci-lint golangci-lint-langserver vp npm hx; do
        command -v "$name" >/dev/null || problem "Missing $name"
    done
    # Check Vite+ directly so a system Node installation cannot mask missing shims.
    for name in node pnpm tsc oxlint oxfmt; do
        [[ -f "$VITE_BIN/$name" && -x "$VITE_BIN/$name" ]] || problem "Missing Vite+ command $name"
    done
    [[ -r "$HOME/.config/vite-plus/env.fish" ]] || problem "Vite+ Fish environment"
}

check_helix() {
    local language report
    local failures='not found|error parsing|failed to (parse|load)|^(Tree-sitter parser|Highlight queries):.*✘'
    debugger_ok "$DEBUGGER_DIR" || problem "Microsoft debugger"
    render_languages | cmp -s - "$HOME/.config/helix/languages.toml" || problem "Helix languages.toml"
    command -v hx >/dev/null || return 0
    for language in go typescript tsx javascript jsx html css astro json jsonc yaml toml dockerfile bash; do
        if ! report=$(hx --health "$language" 2>&1) || grep -Eiq "$failures" <<< "$report"; then
            problem "hx --health $language"
        fi
    done
}

check_environment() {
    PROBLEMS=0
    export PATH="$VITE_BIN:/opt/homebrew/bin:/usr/local/bin:$PATH"
    check_tools
    [[ -f "$HOME/.hushlogin" ]] || problem "Login notices"
    [[ $(login_shell) == "$(command -v fish)" ]] || problem "Fish login shell"
    git_included || problem "Shared Git config"
    config_links check
    check_helix

    if (( PROBLEMS )); then
        echo "$PROBLEMS checks need attention."
        return 1
    fi
    echo "All environment checks passed."
}
