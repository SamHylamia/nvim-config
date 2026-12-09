#!/usr/bin/env bash
# Set up a Debian or Ubuntu x86_64 machine for this Neovim config.
# Clone the config into ~/.config/nvim first, then run this script from there.
# By default the script skips every tool that is already installed, so it is safe to run again.
# With --update, it also updates the tools it manages and syncs plugins to the lock file.
set -euo pipefail

BIN="$HOME/.local/bin"
SHARE="$HOME/.local/share"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
ORIGINAL_PATH="$PATH"
UPDATE=0
RELEASE=""

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33mwarning: %s\033[0m\n' "$*" >&2; }
die() {
  printf '\033[31merror: %s\033[0m\n' "$*" >&2
  exit 1
}
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<'USAGE'
Usage: bootstrap.sh [--update]

Install the tools this Neovim config uses, then its plugins and Treesitter parsers.

  --update  Also update installed tools, and sync plugins to nvim-pack-lock.json.
USAGE
}

parse_args() {
  while [ $# -gt 0 ]; do
    case $1 in
      --update) UPDATE=1 ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        usage >&2
        exit 1
        ;;
    esac
    shift
  done
}

check_setup() {
  if [ "$(uname -m)" != x86_64 ] || ! have apt-get; then
    die "This script supports Debian and Ubuntu on x86_64 only."
  fi
  local here
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [ "$here" != "$(cd "$CONFIG_DIR" 2>/dev/null && pwd)" ]; then
    die "Clone the config into $CONFIG_DIR and run the script from there."
  fi
}

# jq reads release data from the GitHub API.
install_apt_packages() {
  local missing=()
  for pkg in build-essential clangd ripgrep git curl unzip jq shellcheck shfmt; do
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

# Store the latest release of a GitHub repo, as JSON, in RELEASE.
fetch_release() {
  RELEASE="$(curl -fsSL "https://api.github.com/repos/$1/releases/latest")"
}

# Print the tag of the release in RELEASE without a leading v, such as 0.75.0.
release_version() {
  jq -r .tag_name <<<"$RELEASE" | sed 's/^v//'
}

# Download an asset of the release in RELEASE and print the path of the file.
# GitHub reports a SHA-256 digest for each asset, and the download must match it.
download_asset() {
  local name=$1 url digest file
  url="$(jq -r --arg n "$name" '.assets[] | select(.name == $n) | .browser_download_url' \
    <<<"$RELEASE")"
  digest="$(jq -r --arg n "$name" '.assets[] | select(.name == $n) | .digest' <<<"$RELEASE")"
  [ -n "$url" ] || die "The release has no asset named $name."
  case $digest in
    sha256:*) ;;
    *) die "GitHub reports no SHA-256 digest for $name." ;;
  esac
  file="$(mktemp)"
  curl -fsSL -o "$file" "$url"
  if ! printf '%s  %s\n' "${digest#sha256:}" "$file" | sha256sum -c --status -; then
    rm -f "$file"
    die "The checksum of $name doesn't match the one GitHub reports."
  fi
  printf '%s\n' "$file"
}

# Print the installed version of a release tool, such as 0.75.0.
installed_version() {
  case $1 in
    nvim) nvim --version | sed -n '1s/^NVIM v//p' ;;
    fzf) fzf --version | cut -d' ' -f1 ;;
    tree-sitter) tree-sitter --version | cut -d' ' -f2 ;;
    lua-language-server) lua-language-server --version ;;
  esac
}

# Succeed when a release tool should be installed, and leave its latest release in RELEASE.
# That is when the tool is missing, or with --update when a newer release exists.
needs_release() {
  local cmd=$1 repo=$2
  if have "$cmd" && [ "$UPDATE" -eq 0 ]; then
    return 1
  fi
  fetch_release "$repo"
  have "$cmd" || return 0
  [ "$(installed_version "$cmd")" != "$(release_version)" ]
}

# The config needs Neovim 0.12 or later for vim.pack.
nvim_is_recent() {
  have nvim || return 1
  printf '%s\n' 0.12.0 "$(installed_version nvim)" | sort -V -C
}

install_neovim() {
  if nvim_is_recent; then
    needs_release nvim neovim/neovim || return 0
  else
    fetch_release neovim/neovim
  fi
  local dir="$SHARE/nvim-linux-x86_64" file
  log "Installing Neovim $(release_version) to $dir"
  file="$(download_asset nvim-linux-x86_64.tar.gz)"
  rm -rf "$dir"
  tar -xzf "$file" -C "$SHARE"
  rm -f "$file"
  ln -sf "$dir/bin/nvim" "$BIN/nvim"
}

install_uv() {
  if ! have uv; then
    log "Installing uv"
    curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
  elif [ "$UPDATE" -eq 1 ]; then
    log "Updating uv"
    uv self update
  fi
}

install_python_tools() {
  for tool in ty ruff; do
    if ! have "$tool"; then
      log "Installing $tool"
      uv tool install "$tool"
    elif [ "$UPDATE" -eq 1 ] && uv tool list | grep -q "^$tool "; then
      log "Updating $tool"
      uv tool upgrade "$tool"
    fi
  done
}

# fnm adds itself to ~/.bashrc on first install, so new shells find node.
# A new Node.js version starts without global npm packages, so bash-language-server reinstalls.
install_node() {
  local fnm_dir="$SHARE/fnm"
  if ! have fnm && [ ! -x "$fnm_dir/fnm" ]; then
    log "Installing fnm"
    curl -fsSL https://fnm.vercel.app/install | bash
  elif [ "$UPDATE" -eq 1 ] && [ -x "$fnm_dir/fnm" ]; then
    log "Updating fnm"
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
  fi
  export PATH="$fnm_dir:$PATH"
  eval "$(fnm env --shell bash)"
  if ! have node || [ "$UPDATE" -eq 1 ]; then
    log "Installing the latest Node.js LTS"
    fnm install --lts
    fnm default lts-latest
    fnm use lts-latest
  fi
}

install_bash_language_server() {
  if ! have bash-language-server; then
    log "Installing bash-language-server"
    npm install -g bash-language-server
  elif [ "$UPDATE" -eq 1 ]; then
    log "Updating bash-language-server"
    npm install -g bash-language-server@latest
  fi
}

install_fzf() {
  needs_release fzf junegunn/fzf || return 0
  local version file
  version="$(release_version)"
  log "Installing fzf $version"
  file="$(download_asset "fzf-$version-linux_amd64.tar.gz")"
  tar -xzf "$file" -C "$BIN" fzf
  rm -f "$file"
}

install_tree_sitter() {
  needs_release tree-sitter tree-sitter/tree-sitter || return 0
  local file binary
  log "Installing tree-sitter $(release_version)"
  file="$(download_asset tree-sitter-linux-x64.gz)"
  binary="$(mktemp)"
  gunzip -c "$file" >"$binary"
  rm -f "$file"
  chmod 755 "$binary"
  mv "$binary" "$BIN/tree-sitter"
}

install_lua_language_server() {
  needs_release lua-language-server LuaLS/lua-language-server || return 0
  local version file dir="$SHARE/lua-language-server"
  version="$(release_version)"
  log "Installing lua-language-server $version"
  file="$(download_asset "lua-language-server-$version-linux-x64.tar.gz")"
  rm -rf "$dir"
  mkdir -p "$dir"
  tar -xzf "$file" -C "$dir"
  rm -f "$file"
  ln -sf "$dir/bin/lua-language-server" "$BIN/lua-language-server"
}

# wl-copy hangs on ChromeOS, and Neovim prefers it over OSC 52.
check_chromeos_clipboard() {
  if [ -d /opt/google/cros-containers ] && have wl-copy; then
    warn "wl-copy breaks Neovim's clipboard on ChromeOS. Run: sudo apt remove wl-clipboard"
  fi
}

# Neovim installs missing plugins at the revisions in nvim-pack-lock.json when it starts.
# With --update, plugins that are already installed move to those revisions too.
install_plugins() {
  local parsers='require("config.treesitter").parsers'
  if [ "$UPDATE" -eq 1 ]; then
    log "Syncing plugins to the lock file and updating Treesitter parsers"
    nvim --headless \
      +'lua vim.pack.update(nil, { force = true, target = "lockfile" })' \
      +"lua require('nvim-treesitter').update($parsers):wait(600000)" \
      +qa
  else
    log "Installing Neovim plugins and Treesitter parsers"
  fi
  nvim --headless +"lua require('nvim-treesitter').install($parsers):wait(600000)" +qa
  echo
}

main() {
  parse_args "$@"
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
