#!/usr/bin/env bash
# Set up a Debian or Ubuntu x86_64 machine for this Neovim config.
# Clone the config into ~/.config/nvim first, then run this script from there.
# The script skips every tool that is already installed, so it is safe to run again.
set -euo pipefail

BIN="$HOME/.local/bin"
SHARE="$HOME/.local/share"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
ORIGINAL_PATH="$PATH"

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33mwarning: %s\033[0m\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

# Print the tag of a GitHub repo's latest release, such as v0.75.0.
latest_tag() {
  curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" |
    sed 's|.*/tag/||'
}

check_setup() {
  if [ "$(uname -m)" != x86_64 ] || ! have apt-get; then
    echo "This script supports Debian and Ubuntu on x86_64 only." >&2
    exit 1
  fi
  local here
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [ "$here" != "$(cd "$CONFIG_DIR" 2>/dev/null && pwd)" ]; then
    echo "Clone the config into $CONFIG_DIR and run the script from there." >&2
    exit 1
  fi
}

install_apt_packages() {
  local missing=()
  for pkg in build-essential clangd ripgrep git curl unzip shellcheck shfmt; do
    dpkg -s "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
  done
  [ ${#missing[@]} -eq 0 ] && return
  if ! have sudo; then
    warn "sudo is missing, so install these apt packages yourself: ${missing[*]}"
    return
  fi
  log "Installing apt packages: ${missing[*]}"
  sudo apt-get update
  sudo apt-get install -y "${missing[@]}"
}

# The config needs Neovim 0.12 or later for vim.pack.
nvim_is_recent() {
  have nvim || return 1
  local version
  version="$(nvim --version | sed -n '1s/^NVIM v//p')"
  printf '%s\n' 0.12.0 "$version" | sort -V -C
}

install_neovim() {
  nvim_is_recent && return
  local dir="$SHARE/nvim-linux-x86_64"
  log "Installing Neovim to $dir"
  local url=https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
  rm -rf "$dir"
  curl -fsSL "$url" | tar -xz -C "$SHARE"
  ln -sf "$dir/bin/nvim" "$BIN/nvim"
}

install_uv() {
  have uv && return
  log "Installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
}

install_python_tools() {
  for tool in ty ruff; do
    have "$tool" && continue
    log "Installing $tool"
    uv tool install "$tool"
  done
}

# fnm adds itself to ~/.bashrc, so new shells find node.
install_node() {
  local fnm_dir="$SHARE/fnm"
  if ! have fnm && [ ! -x "$fnm_dir/fnm" ]; then
    log "Installing fnm"
    curl -fsSL https://fnm.vercel.app/install | bash
  fi
  export PATH="$fnm_dir:$PATH"
  eval "$(fnm env --shell bash)"
  if ! have node; then
    log "Installing the latest Node.js LTS"
    fnm install --lts
    fnm use lts-latest
  fi
}

install_bash_language_server() {
  have bash-language-server && return
  log "Installing bash-language-server"
  npm install -g bash-language-server
}

install_fzf() {
  have fzf && return
  local tag
  tag="$(latest_tag junegunn/fzf)"
  log "Installing fzf $tag"
  local repo=https://github.com/junegunn/fzf
  curl -fsSL "$repo/releases/download/$tag/fzf-${tag#v}-linux_amd64.tar.gz" |
    tar -xz -C "$BIN" fzf
}

install_tree_sitter() {
  have tree-sitter && return
  log "Installing tree-sitter"
  local repo=https://github.com/tree-sitter/tree-sitter
  local tmp
  tmp="$(mktemp)"
  curl -fsSL "$repo/releases/latest/download/tree-sitter-linux-x64.gz" | gunzip >"$tmp"
  chmod 755 "$tmp"
  mv "$tmp" "$BIN/tree-sitter"
}

install_lua_language_server() {
  have lua-language-server && return
  local tag dir="$SHARE/lua-language-server"
  tag="$(latest_tag LuaLS/lua-language-server)"
  log "Installing lua-language-server $tag"
  local repo=https://github.com/LuaLS/lua-language-server
  rm -rf "$dir"
  mkdir -p "$dir"
  curl -fsSL "$repo/releases/download/$tag/lua-language-server-$tag-linux-x64.tar.gz" |
    tar -xz -C "$dir"
  ln -sf "$dir/bin/lua-language-server" "$BIN/lua-language-server"
}

# wl-copy hangs on ChromeOS, and Neovim prefers it over OSC 52.
check_chromeos_clipboard() {
  if [ -d /opt/google/cros-containers ] && have wl-copy; then
    warn "wl-copy breaks Neovim's clipboard on ChromeOS. Run: sudo apt remove wl-clipboard"
  fi
}

install_plugins() {
  log "Installing Neovim plugins and Treesitter parsers"
  nvim --headless \
    +'lua require("nvim-treesitter").install(require("config.treesitter").parsers):wait(600000)' \
    +qa
  echo
}

main() {
  check_setup
  install_apt_packages
  mkdir -p "$BIN" "$SHARE"
  export PATH="$BIN:$PATH"
  install_neovim
  install_uv
  install_python_tools
  install_node
  install_bash_language_server
  install_fzf
  install_tree_sitter
  install_lua_language_server
  check_chromeos_clipboard
  install_plugins
  log "Done"
  case ":$ORIGINAL_PATH:" in
    *":$BIN:"*) ;;
    *) warn "$BIN isn't on your PATH yet. Log out and back in." ;;
  esac
}

main "$@"
