# Keep Homebrew tools first and include binaries installed with go install.
if not contains -- "$HOME/go/bin" $PATH
    set -gx --append PATH "$HOME/go/bin"
end
