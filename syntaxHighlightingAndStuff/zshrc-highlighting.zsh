# Visual terminal setup extracted from Prakul's ~/.zshrc.
# Source this near the end of ~/.zshrc. Keep zsh-syntax-highlighting last.

# Homebrew environment.
if command -v /opt/homebrew/bin/brew >/dev/null 2>&1; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Starship prompt.
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

# Clipboard helpers.
alias copy='pbcopy'
alias catc='pbcopy <'

# Syntax-highlighted file output.
if command -v bat >/dev/null 2>&1; then
  alias cat="bat --style=plain --paging=never"
fi

# Colorized/icon file listing.
if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons --group-directories-first"
  alias ll="eza -lah --icons"
fi

# Ghostty shell integration is normally injected automatically. If prompt
# markers or command-section selection are not working, uncomment this block.
# if [[ -n "${GHOSTTY_RESOURCES_DIR:-}" ]] && [[ -f "${GHOSTTY_RESOURCES_DIR}/shell-integration/zsh/ghostty-integration" ]]; then
#   source "${GHOSTTY_RESOURCES_DIR}/shell-integration/zsh/ghostty-integration"
# fi

# Syntax highlighting must be sourced after widgets/prompts/completion setup.
if command -v brew >/dev/null 2>&1; then
  ZSH_SYNTAX_HIGHLIGHTING="$(brew --prefix)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  if [ -f "$ZSH_SYNTAX_HIGHLIGHTING" ]; then
    source "$ZSH_SYNTAX_HIGHLIGHTING"
  fi
fi
