#!/bin/bash
# Scan the full Git index, including unchanged files. No tokens or source lines in output.
set -euo pipefail
cd "$(dirname "$0")/.."
git rev-parse --is-inside-work-tree >/dev/null
command -v gitleaks >/dev/null || { echo 'Install the optional scanner with brew install gitleaks.' >&2; exit 2; }
umask 077
scratch=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-audit.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/tree"
git show :.gitignore > "$scratch/allowed"
git ls-files -z --cached > "$scratch/paths"
while IFS= read -r -d '' file; do
    if ! grep -Fxq -- "!/$file" "$scratch/allowed"; then
        printf 'Unexpected staged path: %q\n' "$file" >&2
        exit 1
    fi
    case "$(git ls-files -s -- "$file" | cut -d' ' -f1)" in
        100644|100755) ;;
        *) echo "Refusing a symbolic link or submodule in the index." >&2; exit 1 ;;
    esac
    mkdir -p "$scratch/tree/$(dirname "$file")"
    git cat-file blob ":$file" > "$scratch/tree/$file"
done < "$scratch/paths"
# Also guard against personal paths and addresses that secret scanners can miss.
private_patterns='/Users/[[:alnum:]_.-]+/|/home/[[:alnum:]_.-]+/|[[:alnum:]_.+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}'
if LC_ALL=C grep -ERl "$private_patterns" "$scratch/tree"; then
    echo "Review the listed paths or email addresses before committing." >&2
    exit 1
else
    status=$?
    [[ $status == 1 ]] || exit "$status"
fi
gitleaks dir --no-banner --redact=100 --ignore-gitleaks-allow "$scratch/tree"
echo "Staged file checks passed. Check the commit author email separately."
