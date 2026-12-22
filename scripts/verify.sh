# shellcheck shell=bash
problem() {
    log_status FAIL "$*" >&2
    PROBLEMS=$((PROBLEMS + 1))
}

check_group() {
    local name=$1 before=$PROBLEMS
    shift
    "$@"
    if (( PROBLEMS == before )); then log_status OK "$name"; fi
}

check_tools() {
    local name
    if ! command -v brew >/dev/null; then
        problem "Homebrew is missing from PATH"
    elif ! HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --quiet --file="$ROOT/Brewfile" --no-upgrade; then
        problem "Homebrew could not verify the Brewfile dependencies"
    fi
    for name in starship tmux gh lazygit rg fd fzf bat eza zoxide shellcheck tombi \
                go gopls goimports dlv golangci-lint golangci-lint-langserver vp npm; do
        command -v "$name" >/dev/null || problem "Missing command $name"
    done
    # Check Vite+ directly so a system Node installation cannot mask missing shims.
    for name in node pnpm tsc oxlint oxfmt; do
        [[ -f "$VITE_BIN/$name" && -x "$VITE_BIN/$name" ]] || problem "Missing Vite+ command $name"
    done
    [[ -r "$HOME/.config/vite-plus/env.fish" ]] || problem "Cannot read ~/.config/vite-plus/env.fish"
}

check_shell() {
    local current fish_path
    [[ -f "$HOME/.hushlogin" ]] || problem "Missing ~/.hushlogin"
    if ! fish_path=$(command -v fish); then
        problem "Fish is missing from PATH"
    elif ! current=$(login_shell); then
        problem "Could not read the current login shell"
    elif [[ "$current" != "$fish_path" ]]; then
        problem "Login shell is $current, expected $fish_path"
    fi
    if ! command -v git >/dev/null; then
        problem "Git is missing from PATH"
    elif ! git_included; then
        problem "$HOME/.config/git/config does not include the shared defaults"
    fi
}

check_helix() {
    local language report detail
    local failures='not found|error parsing|failed to (parse|load)|^(Tree-sitter parser|Highlight queries):.*✘'
    debugger_ok "$DEBUGGER_DIR" || problem "Microsoft js-debug $JS_DEBUG_VERSION is missing or invalid"
    render_languages | cmp -s - "$HOME/.config/helix/languages.toml" ||
        problem "$HOME/.config/helix/languages.toml is missing or out of date"
    if ! command -v hx >/dev/null; then
        problem "Helix (hx) is missing from PATH"
        return 0
    fi
    for language in go typescript tsx javascript jsx html css astro json jsonc yaml toml dockerfile bash; do
        # Helix emits ANSI formatting even when its output is captured.
        if ! report=$(hx --health "$language" 2>&1 | sed $'s/\033\\[[0-9;]*m//g; s/^[[:space:]]*//'); then
            detail=${report%%$'\n'*}
        elif ! detail=$(grep -Eim1 "$failures" <<< "$report"); then
            continue
        fi
        problem "hx --health $language${detail:+ ($detail)}"
    done
}

check_environment() {
    PROBLEMS=0
    export PATH="$VITE_BIN:/opt/homebrew/bin:/usr/local/bin:$PATH"
    log_section "Environment checks"
    check_group "Brewfile and command-line tools" check_tools
    check_group "Login shell and Git defaults" check_shell
    check_group "Configuration links (${#CONFIG_FILES[@]})" config_links check
    check_group "Helix, debugger and language tools" check_helix

    if (( PROBLEMS == 1 )); then
        log_section "1 check needs attention." >&2
        return 1
    elif (( PROBLEMS )); then
        log_section "$PROBLEMS checks need attention." >&2
        return 1
    fi
    log_section "All environment checks passed."
}
