# Optional Bash mirror of the visual setup.
# Prakul's original ~/.bashrc does not contain the highlighting setup; the real
# setup is in ~/.zshrc. Use this only if you also want Bash to look similar.

# Ghostty shell integration for Bash. This must be near the top of ~/.bashrc.
# macOS /bin/bash does not support Ghostty automatic integration reliably.
if [ -n "${GHOSTTY_RESOURCES_DIR:-}" ] && [ -f "${GHOSTTY_RESOURCES_DIR}/shell-integration/bash/ghostty.bash" ]; then
  builtin source "${GHOSTTY_RESOURCES_DIR}/shell-integration/bash/ghostty.bash"
fi

# Homebrew environment.
if command -v /opt/homebrew/bin/brew >/dev/null 2>&1; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Starship prompt for Bash.
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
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
