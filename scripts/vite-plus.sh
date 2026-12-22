# shellcheck shell=bash
# Each entry pairs a tested package version with a command it provides.
VP_TOOLS=(
    'typescript@7.1.2:tsc'
    'oxlint@1.99.0:oxlint'
    'oxfmt@0.84.0:oxfmt'
    'vscode-langservers-extracted@4.10.0:vscode-html-language-server'
    '@tailwindcss/language-server@0.16.0:tailwindcss-language-server'
    '@astrojs/language-server@2.17.5:astro-ls'
    'yaml-language-server@2.0.0:yaml-language-server'
    'dockerfile-language-server-nodejs@0.15.0:docker-langserver'
    'bash-language-server@5.8.1:bash-language-server'
)

setup_vite_plus() {
    local entry count=0
    local -a missing
    export VP_SELF_SETUP_NO_MODIFY_PATH=1 VP_SETUP_NODE_VERSION=lts
    # Leave existing version preferences and project pins alone on later runs.
    if [[ ! -s "$HOME/.config/vite-plus/config.json" ]]; then
        vp env off bun
        vp env off yarn
        vp env on node
        vp env on npm
        vp env on pnpm
        vp env default lts pnpm@latest
    fi
    if [[ ! -r "$HOME/.config/vite-plus/env.fish" || ! -x "$VP_BIN/node" || ! -x "$VP_BIN/pnpm" ]]; then
        vp env setup
    fi
    export PATH="$VP_BIN:$PATH"
    vp --help >/dev/null
    for entry in "${VP_TOOLS[@]}"; do
        if [[ ! -x "$VP_BIN/${entry##*:}" ]]; then
            missing[count]=${entry%:*}
            count=$((count + 1))
        fi
    done
    if ((count)); then
        vp install -g --ignore-scripts "${missing[@]}"
    fi
}
