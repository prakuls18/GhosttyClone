#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
FORCE=0
DRY_RUN=0
INSTALL_BREW=1
UPDATE_ZSHRC=1
INSTALL_GHOSTTY=1
INSTALL_STARSHIP=1

usage() {
  cat <<'EOF'
Usage:
  ./install.sh [options]

Default behavior:
  - Installs Homebrew dependencies if Homebrew exists.
  - Copies reusable snippets into ~/.config/syntaxHighlightingAndStuff.
  - Adds one source block to ~/.zshrc if it is not already present.
  - Installs Ghostty and Starship configs only if those files do not exist.
  - Does not overwrite existing Ghostty or Starship configs unless --force is set.

Options:
  --force        Back up and replace existing Ghostty/Starship configs.
  --dry-run      Print what would happen without changing files.
  --no-brew      Do not run brew install.
  --no-zshrc     Do not modify ~/.zshrc.
  --no-ghostty   Do not install ~/.config/ghostty/config.
  --no-starship  Do not install ~/.config/starship.toml.
  -h, --help     Show this help.
EOF
}

while (($# > 0)); do
  case "$1" in
    --force)
      FORCE=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --no-brew)
      INSTALL_BREW=0
      shift
      ;;
    --no-zshrc)
      UPDATE_ZSHRC=0
      shift
      ;;
    --no-ghostty)
      INSTALL_GHOSTTY=0
      shift
      ;;
    --no-starship)
      INSTALL_STARSHIP=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

say_do() {
  if ((DRY_RUN == 1)); then
    printf 'DRY RUN: %q' "$1"
    shift
    for arg in "$@"; do
      printf ' %q' "$arg"
    done
    printf '\n'
  else
    "$@"
  fi
}

backup_if_present() {
  local path="$1"

  if [[ -e "$path" || -L "$path" ]]; then
    say_do cp "$path" "${path}.backup-${STAMP}"
    echo "Backed up $path -> ${path}.backup-${STAMP}"
  fi
}

install_file_if_safe() {
  local source="$1"
  local target="$2"
  local label="$3"

  if [[ -e "$target" || -L "$target" ]]; then
    if ((FORCE == 0)); then
      echo "Skipped $label because $target already exists."
      echo "Run with --force to back it up and replace it, or copy settings manually."
      return
    fi

    backup_if_present "$target"
  fi

  say_do mkdir -p "$(dirname "$target")"
  say_do cp "$source" "$target"
  echo "Installed $label -> $target"
}

append_source_block() {
  local rc_file="$1"
  local source_path="$2"
  local marker="syntaxHighlightingAndStuff"

  if [[ -f "$rc_file" ]] && grep -q "$marker" "$rc_file"; then
    echo "$rc_file already has the $marker source block"
    return
  fi

  backup_if_present "$rc_file"

  if ((DRY_RUN == 1)); then
    echo "DRY RUN: append source block to $rc_file"
    return
  fi

  touch "$rc_file"
  cat >>"$rc_file" <<EOF

# >>> syntaxHighlightingAndStuff >>>
if [ -f "$source_path" ]; then
  source "$source_path"
fi
# <<< syntaxHighlightingAndStuff <<<
EOF
  echo "Added source block to $rc_file"
}

if ((INSTALL_BREW == 1)); then
  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew was not found."
    echo "Install it from https://brew.sh, or rerun with --no-brew and install dependencies manually."
    exit 1
  fi

  echo "Installing terminal visual dependencies..."
  say_do brew install starship zsh-syntax-highlighting bat eza
  say_do brew install --cask font-jetbrains-mono-nerd-font || true
fi

say_do mkdir -p "$HOME/.config/syntaxHighlightingAndStuff"
say_do cp "$SCRIPT_DIR/zshrc-highlighting.zsh" "$HOME/.config/syntaxHighlightingAndStuff/zshrc-highlighting.zsh"
echo "Installed reusable zsh snippet -> $HOME/.config/syntaxHighlightingAndStuff/zshrc-highlighting.zsh"

if ((INSTALL_GHOSTTY == 1)); then
  install_file_if_safe "$SCRIPT_DIR/ghostty-config" "$HOME/.config/ghostty/config" "Ghostty config"
fi

if ((INSTALL_STARSHIP == 1)); then
  install_file_if_safe "$SCRIPT_DIR/starship.toml" "$HOME/.config/starship.toml" "Starship config"
fi

if ((UPDATE_ZSHRC == 1)); then
  append_source_block "$HOME/.zshrc" "$HOME/.config/syntaxHighlightingAndStuff/zshrc-highlighting.zsh"
fi

echo
echo "Done. Restart Ghostty or open a new tab/window."
echo "If icons look wrong, set Ghostty's font to JetBrainsMonoNL Nerd Font Mono."
