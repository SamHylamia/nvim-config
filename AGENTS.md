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

The dotfiles repo sets up each machine with `~/.local/bin/dotfiles-bootstrap`, which does this:

- It installs apt basics, such as build-essential for `cc`, and mise.
- It installs the general tools pinned in `~/.config/mise/config.toml`, such as Neovim.
- It clones this repo if it's missing, then runs `bootstrap.sh` from here.

This repo's `bootstrap.sh` sets up what only this config needs:

- It links `mise.toml` into `~/.config/mise/conf.d/nvim.toml` and runs `mise install`.
  mise reads a project's `mise.toml` only inside that project.
  The link makes these tools part of the global config, so they work in every directory.
- It syncs plugins to the revisions in `nvim-pack-lock.json`.
- It installs and updates the Treesitter parsers listed in `treesitter.lua`.

Running it again is safe, and it brings the machine in line with the repo after a `git pull`.

`mise.toml` pins every tool to an exact version, so nothing updates without Sam's say.
To update, run `mise upgrade --bump`, or add `--interactive` to pick tools, then commit the pins.
The command writes through the link into this repo's `mise.toml`.
mise checks downloads against published checksums.
It also hides releases younger than its `minimum_release_age`, but an exact pin still installs.

| Tool | Where it's pinned | mise backend |
| --- | --- | --- |
| Neovim, Node.js, uv, fzf, ripgrep | dotfiles `~/.config/mise/config.toml` | aqua and core |
| ruff, ty, tree-sitter, lua-language-server, shellcheck, shfmt | `mise.toml` | aqua |
| bash-language-server | `mise.toml` | npm, using mise's Node.js |
| clangd | `mise.toml` | GitHub releases |

When a tool joins this config, add it to `mise.toml` and to this table.
A general tool that the shell also uses belongs in the dotfiles config instead.

To move plugins to newer versions, run `:lua vim.pack.update()` on one machine and commit the lock.

Some features need tools outside Neovim:

| Feature | Needs | Without it |
| --- | --- | --- |
| Treesitter parsers for Python, bash and C++ | `tree-sitter` CLI and `cc` | Regex highlighting |
| System clipboard | `wl-clipboard`, `xclip` or a terminal with OSC 52 | No clipboard sync |
| Finder | `fzf` | No finder mappings |
| lazygit window | `lazygit` | No `<leader>gg` |
| Claude Code connection | `claude` | No claudecode.nvim |
| justfile language server | `just-lsp` | No LSP in justfiles |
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
  They change into the directory when Neovim starts with a single directory argument,
  reload files changed outside Neovim, restore the cursor position and set up commit messages.
- `lua/config/lsp.lua` enables language servers and sets diagnostics, completion and formatting.
- `lua/config/ui.lua` sets the colorscheme, statusline, which-key and indent guides.
- `lua/config/git.lua` sets up gitsigns, its hunk mappings and the lazygit window.
- `lazygit.yml` is added to lazygit's config when lazygit runs inside Neovim.
- `lua/config/claude.lua` sets up claudecode.nvim.
- `lua/config/finder.lua` sets up fzf-lua and its mappings.
- `lua/config/treesitter.lua` installs parsers and starts Treesitter highlighting.
- `mise.toml` pins the tools that only this config uses.
- `bootstrap.sh` installs those tools, the plugins and the parsers.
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
- claudecode.nvim lets a Claude Code session in another terminal connect to Neovim.
  Claude then sees the selection and open files, and shows its edits as diffs.
  Claude doesn't run inside Neovim, so its terminal and mappings are off.
  It follows the latest release, not `main`.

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
| just | just-lsp |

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
- `<leader>gg` opens lazygit in a floating window.

In the completion menu, `<Tab>` and `<S-Tab>` select, `<CR>` accepts and `<Esc>` closes it.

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
- 2026-12-09: Replaced both with mise. Dotfiles installs general tools, this repo its own tools.
- 2026-12-09: Pin every tool to an exact version. `mise upgrade --bump` is the only way to update.
- 2026-12-09: Neovim is a general tool, pinned in dotfiles. clangd comes from GitHub, not apt.
- 2026-12-10: `nvim <dir>` changes into that directory, so the finder searches it.
- 2026-12-18: Added from the devcontainer image's default config: reloading changed files,
  restoring the cursor, commit message spelling, just-lsp, fzf-lua for `vim.ui.select`,
  indent guides, VS Code keys in the completion menu and the lazygit window.
- 2026-12-18: Moved claudecode.nvim here from the personal-setup feature, as a connection only.
