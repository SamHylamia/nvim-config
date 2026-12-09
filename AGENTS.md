# Neovim config

This is Sam's personal Neovim config.
It lives in its own repo, `github.com/SamHylamia/nvim-config`, which uses SHA-256 object IDs.
To set up a new machine, clone the config and run the bootstrap script:

```sh
git clone git@github.com:SamHylamia/nvim-config.git ~/.config/nvim
~/.config/nvim/bootstrap.sh
```

The dotfiles repo at `~/.dotfiles` doesn't track this config.

## Goals

- The main use is software development.
- Keep the setup small.
  Add only what Sam asks for or what the setup can't work without.
- Offer everything else as a suggestion, and let Sam decide.
- Recommend the better approach when a request has one, and explain the trade-off.
- Keep `init.lua` to `require` calls. Put settings in modules under `lua/config/`.

## Environments

The same config runs on three kinds of machine:

- Baguette, a Debian container on ChromeOS.
- Linux servers, usually over SSH.
- Linux desktops.

Never assume a tool is installed.
Check with `vim.fn.executable()` and skip the feature when the tool is missing.

## Bootstrap

`bootstrap.sh` installs every tool the config uses, on Debian or Ubuntu x86_64 only.
It skips each tool that is already on PATH, so running it again is safe.
It ends by installing the plugins and the Treesitter parsers listed in `treesitter.lua`.

`bootstrap.sh --update` also updates the tools, except apt packages, which apt updates.
It syncs plugins to the revisions in `nvim-pack-lock.json`, so every machine runs the same ones.
To move plugins to newer versions, run `:lua vim.pack.update()` on one machine and commit the lock.

The script checks each GitHub release download against the SHA-256 digest from GitHub's API.
It stops if the digest is missing or doesn't match.
Tools go to `~/.local/bin` beside Sam's other tools, by Sam's choice.

| Tool | Source |
| --- | --- |
| build-essential, clangd, ripgrep, git, curl, unzip, jq, shellcheck, shfmt | apt |
| Neovim | GitHub release tarball, unpacked into `~/.local/share/nvim-linux-x86_64` |
| uv | Astral's install script |
| ty, ruff | `uv tool install` |
| fnm | fnm's install script, which adds itself to `~/.bashrc` |
| Node.js | `fnm install --lts` |
| bash-language-server | `npm install -g` |
| fzf, tree-sitter | GitHub release binaries |
| lua-language-server | GitHub release, unpacked into `~/.local/share/lua-language-server` |

When a new tool joins the config, add it to `bootstrap.sh` and to this table.

Some features need tools outside Neovim:

| Feature | Needs | Without it |
| --- | --- | --- |
| Treesitter parsers for Python, bash and C++ | `tree-sitter` CLI and `cc` | Regex highlighting |
| System clipboard | `wl-clipboard`, `xclip` or a terminal with OSC 52 | No clipboard sync |
| Finder | `fzf` | No finder mappings |
| Icons | A Nerd Font in the local terminal | Icons show as boxes |

`lua/config/clipboard.lua` copies with OSC 52 when no clipboard tool is installed.
Terminals refuse OSC 52 reads, so `p` pastes the last yank from Neovim.
Paste text from other apps with the terminal's paste key.
Don't install `wl-clipboard` on Baguette.
The ChromeOS display server lacks the protocol that lets it run in the background, so it hangs.
Neovim prefers it over OSC 52, so the clipboard then fails without an error.

## Layout

- `init.lua` loads the modules in order.
- `lua/config/options.lua` sets the leader and editor options.
- `lua/config/clipboard.lua` sets up OSC 52 copying when no clipboard tool exists.
- `lua/config/keymaps.lua` holds mappings that Neovim lacks by default.
- `lua/config/autocmds.lua` holds autocommands that belong to no other module.
- `lua/config/lsp.lua` enables language servers and sets diagnostics, completion and formatting.
- `lua/config/ui.lua` sets the colorscheme, statusline and which-key.
- `lua/config/git.lua` sets up gitsigns and its hunk mappings.
- `lua/config/finder.lua` sets up fzf-lua and its mappings.
- `lua/config/treesitter.lua` installs parsers and starts Treesitter highlighting.
- `nvim-pack-lock.json` pins plugin versions. `vim.pack` writes it, so don't edit it by hand.
- `lsp/<name>.lua` holds one server config each.
  Neovim loads these files from the runtime path.

## Plugins

Neovim 0.12 and later has a plugin manager (`vim.pack`), LSP configuration and LSP completion.
The config uses those, plus these plugins:

- nvim-treesitter, on its `main` branch, compiles parsers that Neovim doesn't bundle.
- tokyonight.nvim is the colorscheme, in its default `moon` style.
- lualine.nvim draws the statusline.
- which-key.nvim shows the mappings that can follow a partly typed key sequence.
- gitsigns.nvim marks changed lines and stages or resets hunks.
- fzf-lua finds files, text, buffers, help, diagnostics and symbols.
- nvim-web-devicons gives lualine, which-key and fzf-lua their icons.

Icons come from the local terminal's font, so they also work over SSH.
gitsigns treats `~/.dotfiles` as a worktree with `$HOME` as its top level.
Without that, gitsigns ignores dotfiles such as `.bashrc`, because it can't find the bare repo.

Add plugins with `vim.pack.add()` in the module that uses them.
Commit `nvim-pack-lock.json` with each change so every machine installs the same versions.
Run `:lua vim.pack.update()` to update plugins.
Don't add lazy.nvim, Mason or nvim-lspconfig without Sam's approval.

## Language servers

| Language | Server |
| --- | --- |
| Python | ty and ruff |
| C and C++ | clangd |
| Shell | bash-language-server |
| Lua | lua_ls |

Ruff turns off its hover so that only ty answers `K`.

Saving a file formats it in two cases:

- ruff formats every Python file.
- clangd formats C and C++ only when the project has a `.clang-format` file.
  Without one, clangd would apply LLVM style to code that uses another style.

To add a language, create `lsp/<name>.lua` and add the name to `servers` in `lsp.lua`.

## Default mappings worth knowing

Neovim maps these itself, so the config doesn't repeat them:

- `K` shows hover documentation.
- `grn` renames the symbol.
- `gra` lists code actions.
- `grr` lists references.
- `gri` goes to the implementation.
- `grt` goes to the type definition.
- `gO` lists document symbols.
- `Ctrl-]` goes to the definition.
- `[d` and `]d` move between diagnostics.
- `Ctrl-S` in insert mode shows the signature.

## Custom mappings

- `<Esc>` clears the search highlight.
- `]c` and `[c` jump between hunks, and keep their diff-mode meaning in diff mode.
- `<leader>hs` stages a hunk and `<leader>hr` resets it.
- `<leader>hp` previews a hunk and `<leader>hb` shows blame for the line.

- `<leader>ff` finds files and `<leader>fg` greps the project.
- `<leader>fb` finds buffers and `<leader>fh` finds help.
- `<leader>fd` lists diagnostics and `<leader>fs` lists symbols in the file.
- `<leader>fr` resumes the last search.

The leader is Space.

## Decisions

Record each suggestion Sam accepts or declines here, with the date, so it isn't offered again.

- 2026-12-09: Use native LSP and `vim.pack`, with no plugin manager.
- 2026-12-09: Languages are Python with ruff and ty, C and C++, and shell.
- 2026-12-09: Accepted Treesitter, format on save and the system clipboard.
- 2026-12-09: Accepted relative numbers, highlight on yank, and visible tabs and trailing spaces.
- 2026-12-09: Postponed a fuzzy finder.
- 2026-12-09: Added lua_ls for editing this config.
- 2026-12-09: Clipboard uses OSC 52 for copies, with no paste from other apps through `p`.
- 2026-12-09: Added tokyonight, lualine, which-key and gitsigns.
- 2026-12-09: Turned on cursorline for both the line and its number.
- 2026-12-09: Picked lualine over mini.statusline for its tokyonight theme.
- 2026-12-09: Turned icons on, because Sam's terminal has a Nerd Font.
- 2026-12-09: Picked fzf-lua over telescope and fff.nvim.
- 2026-12-09: Confirmed OSC 52 copying works in Chrome's Terminal through herdr.
- 2026-12-09: Moved the config from the dotfiles repo to its own repo, `nvim-config`.
- 2026-12-09: Added `bootstrap.sh`. It installs shared tools such as uv and fzf too, if missing.
- 2026-12-09: Kept tools in `~/.local/bin`, not a directory only Neovim sees.
- 2026-12-09: Install Neovim in the home directory like the other tools, so it needs no sudo.
- 2026-12-09: Added shellcheck and shfmt, which bash-language-server uses for linting.
- 2026-12-09: Added checksum checks on GitHub downloads, and a `--update` flag to `bootstrap.sh`.
