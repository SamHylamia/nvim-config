#!/usr/bin/env bash
# Install this Neovim config's tools, plugins and Treesitter parsers.
# It needs mise, Neovim and a C compiler, which the dotfiles bootstrap installs.
# Running this script again syncs the machine with the repo.
# That means the tool versions in mise.toml, the plugin revisions and the parsers.
set -euo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
MISE_CONF_D="${XDG_CONFIG_HOME:-$HOME/.config}/mise/conf.d"

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33mwarning: %s\033[0m\n' "$*" >&2; }
die() {
  printf '\033[31merror: %s\033[0m\n' "$*" >&2
  exit 1
}
have() { command -v "$1" >/dev/null 2>&1; }

check_setup() {
  local here
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [ "$here" != "$(cd "$CONFIG_DIR" 2>/dev/null && pwd)" ]; then
    die "Clone the config into $CONFIG_DIR and run the script from there."
  fi
  # Treesitter compiles parsers with cc.
  for cmd in mise cc; do
    have "$cmd" || die "$cmd is missing. Install it first, for example with the dotfiles bootstrap."
  done
}

# mise only reads a project's mise.toml inside that project.
# Linking it into conf.d makes it part of the global config, so the tools work in every directory.
install_tools() {
  log "Installing the tools in mise.toml"
  mkdir -p "$MISE_CONF_D"
  ln -sfn "$CONFIG_DIR/mise.toml" "$MISE_CONF_D/nvim.toml"
  mise install
  eval "$(mise env --shell bash)"
  have nvim || die "nvim is missing. Install it first, for example with the dotfiles bootstrap."
}

# wl-copy hangs on ChromeOS, and Neovim prefers it over OSC 52.
check_chromeos_clipboard() {
  if [ -d /opt/google/cros-containers ] && have wl-copy; then
    warn "wl-copy breaks Neovim's clipboard on ChromeOS. Run: sudo apt remove wl-clipboard"
  fi
}

# Neovim installs missing plugins at the revisions in nvim-pack-lock.json when it starts.
# The update call moves plugins that are already installed to those revisions too.
sync_plugins() {
  log "Syncing plugins to the lock file and installing Treesitter parsers"
  local parsers='require("config.treesitter").parsers'
  nvim --headless \
    +'lua vim.pack.update(nil, { force = true, target = "lockfile" })' \
    +"lua require('nvim-treesitter').install($parsers):wait(600000)" \
    +"lua require('nvim-treesitter').update($parsers):wait(600000)" \
    +qa
  echo
}

main() {
  check_setup
  cd "$HOME"
  install_tools
  check_chromeos_clipboard
  sync_plugins
  log "Done"
}

main "$@"
