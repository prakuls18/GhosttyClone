# Syntax Highlighting And Ghostty Setup

This folder is a sanitized copy of the visual terminal setup: Ghostty colors,
Starship prompt, zsh syntax highlighting, `bat`, `eza`, and clipboard helpers.
It intentionally excludes personal PATH entries, cloud SDK paths, SSH hosts,
tokens, Conda, Obsidian automation, and project-specific shell functions.

## Files

- `ghostty-config`: Ghostty theme/font/window settings.
- `starship.toml`: Prompt colors and shape.
- `zshrc-highlighting.zsh`: The useful visual pieces from `~/.zshrc`.
- `bashrc-optional.bash`: Optional Bash version. The original Bash config did
  not contain the highlighting setup.
- `install.sh`: Convenience installer with safe defaults. It does not overwrite
  existing Ghostty or Starship configs unless run with `--force`.

## Build And Install The Custom macOS App

The `feat/pane-groups-v1.3.1` branch includes the custom pane features on
Ghostty v1.3.1 and the Darwin static archive build fix. Build the optimized
app from the repository root:

```sh
macos/build.nu --configuration ReleaseLocal --action build
bash macos/postbuild-local-trust.sh --source-app macos/build/ReleaseLocal/Ghostty.app
```

Use `ReleaseLocal` for everyday use; Debug builds include expensive runtime
checks. The build requires the repository's Zig version, Nushell, Xcode,
and the Metal toolchain.

The install script copies the app to `~/Applications/GhosttyDev.app`, sets a
stable local bundle identifier, adds folder permission descriptions, and signs
the copy. It resets that app's folder permissions so macOS can prompt again.
Use `--no-reset-tcc` to preserve existing permissions, or `--target-app` to
choose a different install path. Run `bash macos/postbuild-local-trust.sh --help`
for all options.

For shells that unexpectedly lose colors, check `NO_COLOR` and `TERM` in the
terminal. If `NO_COLOR` is set unintentionally, use `unset NO_COLOR; exec zsh -l`.

## Install The Shell Setup

From this folder:

```sh
chmod +x install.sh
./install.sh
```

The installer:

1. Installs `starship`, `zsh-syntax-highlighting`, `bat`, `eza`, and the
   JetBrains Mono Nerd Font with Homebrew.
2. Copies `zshrc-highlighting.zsh` to
   `~/.config/syntaxHighlightingAndStuff/zshrc-highlighting.zsh`.
3. Adds a source block to `~/.zshrc` if it is not already present.
4. Copies `ghostty-config` to `~/.config/ghostty/config` only if that file does
   not already exist.
5. Copies `starship.toml` to `~/.config/starship.toml` only if that file does
   not already exist.

It will not clobber an existing Ghostty or Starship config by default. To back
up and replace those files anyway:

```sh
./install.sh --force
```

To preview changes:

```sh
./install.sh --dry-run
```

To avoid touching `~/.zshrc`:

```sh
./install.sh --no-zshrc
```

Restart Ghostty or open a new tab after running it.

## Installer Safety

The shell script is a convenience path for people who want a quick setup. It is
not required; the manual setup below is the better path for developers who
already have heavily customized dotfiles.

By default, `install.sh` is intentionally conservative:

- It does not overwrite existing `~/.config/ghostty/config`.
- It does not overwrite existing `~/.config/starship.toml`.
- It adds one marked source block to `~/.zshrc` and skips it on later runs.
- It backs up `.zshrc` before appending the source block.
- It copies the reusable zsh snippet to
  `~/.config/syntaxHighlightingAndStuff/zshrc-highlighting.zsh`.

Use these flags for stricter control:

```sh
./install.sh --dry-run       # preview changes without writing files
./install.sh --no-zshrc      # do not touch ~/.zshrc
./install.sh --no-brew       # do not install Homebrew packages
./install.sh --no-ghostty    # do not install Ghostty config
./install.sh --no-starship   # do not install Starship config
./install.sh --force         # back up and replace Ghostty/Starship configs
```

For an existing setup, a good low-risk flow is:

```sh
./install.sh --dry-run --no-brew
./install.sh --no-brew --no-ghostty --no-starship
```

Then manually copy only the Ghostty or Starship settings you want.

## Manual Setup

Install dependencies:

```sh
brew install starship zsh-syntax-highlighting bat eza
brew install --cask font-jetbrains-mono-nerd-font
```

Copy configs:

```sh
mkdir -p ~/.config/ghostty
cp ghostty-config ~/.config/ghostty/config
cp starship.toml ~/.config/starship.toml
```

Add this near the end of `~/.zshrc`:

```sh
source /path/to/syntaxHighlightingAndStuff/zshrc-highlighting.zsh
```

The `zsh-syntax-highlighting` source line should remain last, after prompt,
completion, aliases, and shell widgets.

On an Apple Silicon Homebrew install, the script usually lives here:

```sh
/opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
```

## What Creates The Look

- Ghostty: `theme = Synthwave` provides the terminal palette.
- Ghostty: `font-family = "JetBrainsMonoNL Nerd Font Mono"` enables icons.
- Starship: the directory is neon cyan and the prompt arrows are hot pink.
- `zsh-syntax-highlighting`: colors commands as you type.
- `bat`: `cat` is aliased to syntax-highlighted file output.
- `eza`: `ls` and `ll` are colorized and use Nerd Font icons.
- `copy` and `catc`: small aliases around `pbcopy`.

Useful commands after setup:

```sh
ls
ll
cat README.md
copy < some-file.txt
catc some-file.txt
```

## Ghostty Fork With Pane Groups

The pane feature lives on this branch:

```sh
git clone --branch feat/pane-groups https://github.com/prakuls18/GhosttyClone.git
cd GhosttyClone
zig build
open zig-out/Ghostty.app
```

If you already cloned the repo:

```sh
git fetch origin
git switch feat/pane-groups
git pull
zig build
open zig-out/Ghostty.app
```

## Pane Group Usage

- Command-click a pane to toggle it for group assignment.
- Selected panes show a dashed white border.
- Use `Window > Pane Groups > Assign to Group 1` through `Assign to Group 9`.
- Keyboard shortcuts are Control-Command-1 through Control-Command-9.
- If no panes are selected, assigning a group applies to the focused pane.
- `Window > Pane Groups > Clear Group` or Control-Command-0 clears the group
  from selected panes, or from the focused pane if nothing is selected.
- `Window > Pane Groups > Clear Selection` clears the dashed selection overlay.
- Grouped panes draw colored borders. Shared edges between adjacent panes in the
  same group are hidden so the group reads as one visual unit.

## Command-Style Terminal Selection

The fork also adds command-section selection based on Ghostty shell integration.
A command section means the prompt, the typed command, and that command's output.

Default macOS bindings in the fork:

```conf
Shift-Command-Up: select the most recent command section
Shift-Command-Down: remove the oldest command section from the selection
```

Repeated Shift-Command-Up grows the selection to include earlier command
sections. Shift-Command-Down shrinks it back.

This requires Ghostty shell integration because Ghostty needs semantic prompt
markers. The copied Ghostty config leaves the default behavior enabled:

```conf
shell-integration = detect
```

If zsh prompt markers do not work, add this to `~/.zshrc` before
`zsh-syntax-highlighting`:

```zsh
if [[ -n $GHOSTTY_RESOURCES_DIR ]]; then
  source "$GHOSTTY_RESOURCES_DIR"/shell-integration/zsh/ghostty-integration
fi
```

For Bash, put this near the top of `~/.bashrc`:

```bash
if [ -n "${GHOSTTY_RESOURCES_DIR}" ]; then
  builtin source "${GHOSTTY_RESOURCES_DIR}/shell-integration/bash/ghostty.bash"
fi
```

If you want explicit keybinds in Ghostty config, add:

```conf
keybind = super+shift+up=select_command_section
keybind = super+shift+down=unselect_command_section
```
