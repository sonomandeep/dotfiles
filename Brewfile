# Terminal, editor and daily tools
cask "ghostty"
unless Dir.glob(File.expand_path("~/Library/Fonts/JetBrainsMono-Regular.*")).any? ||
       Dir.glob("/Library/Fonts/JetBrainsMono-Regular.*").any?
  cask "font-jetbrains-mono"
end
brew "fish"
brew "starship"
brew "tmux"
brew "helix"
brew "git"
brew "gh"
brew "lazygit"
brew "ripgrep"
brew "fd"
brew "fzf"
brew "bat"
brew "eza"
brew "zoxide"

# Go
brew "go"
brew "gopls"
brew "goimports"
brew "delve"
brew "golangci-lint"
brew "golangci-lint-langserver"

# Native language tools
brew "shellcheck"
brew "tombi"

# Vite+ manages Node and pnpm. Its tap provides the standalone vp binary.
tap "voidzero-dev/vite-plus", "https://github.com/voidzero-dev/vite-plus"
brew "voidzero-dev/vite-plus/vp"
