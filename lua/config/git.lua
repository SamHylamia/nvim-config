-- gitsigns shows changed lines in the sign column and acts on hunks.
vim.pack.add({ "https://github.com/lewis6991/gitsigns.nvim" })

-- The dotfiles repo is bare, with $HOME as its work tree, so gitsigns can't find it alone.
local dotfiles = vim.fs.joinpath(vim.env.HOME, ".dotfiles")
local worktrees = {}
if vim.fn.isdirectory(dotfiles) == 1 then
  worktrees = { { toplevel = vim.env.HOME, gitdir = dotfiles } }
end

require("gitsigns").setup({
  worktrees = worktrees,
  on_attach = function(buf)
    local gs = require("gitsigns")
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
    end

    -- ]c and [c keep their diff-mode meaning and jump between hunks elsewhere.
    map("n", "]c", function()
      if vim.wo.diff then
        vim.cmd.normal({ "]c", bang = true })
      else
        gs.nav_hunk("next")
      end
    end, "Next hunk")
    map("n", "[c", function()
      if vim.wo.diff then
        vim.cmd.normal({ "[c", bang = true })
      else
        gs.nav_hunk("prev")
      end
    end, "Previous hunk")

    map("n", "<leader>hs", gs.stage_hunk, "Stage hunk")
    map("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
    map("n", "<leader>hp", gs.preview_hunk, "Preview hunk")
    map("n", "<leader>hb", gs.blame_line, "Blame line")
  end,
})

require("which-key").add({ { "<leader>h", group = "Git hunks" } })

-- lazygit in a floating window. lazygit.yml makes its `e` open files in this Neovim.
if vim.fn.executable("lazygit") == 1 then
  local overlay = vim.fs.joinpath(vim.fn.stdpath("config"), "lazygit.yml")

  -- LG_CONFIG_FILE replaces lazygit's own config, so name the user's config first when it exists.
  -- lazygit fails on a missing file in the list.
  local function config_files()
    local files = vim.env.LG_CONFIG_FILE
    if not files or files == "" then
      local result = vim.system({ "lazygit", "--print-config-dir" }, { text = true }):wait()
      local dir = vim.trim(result.stdout or "")
      local user_config = vim.fs.joinpath(dir, "config.yml")
      files = (dir ~= "" and vim.uv.fs_stat(user_config)) and user_config or nil
    end
    return files and (files .. "," .. overlay) or overlay
  end

  local function open_lazygit()
    -- Start in the file's directory, so lazygit finds the file's repository.
    local file_dir = vim.fn.expand("%:p:h")
    local cwd = vim.fn.isdirectory(file_dir) == 1 and file_dir or vim.fn.getcwd()

    local width = math.floor(vim.o.columns * 0.9)
    local height = math.floor(vim.o.lines * 0.9)
    local buf = vim.api.nvim_create_buf(false, true)
    local win = vim.api.nvim_open_win(buf, true, {
      relative = "editor",
      width = width,
      height = height,
      row = math.floor((vim.o.lines - height) / 2),
      col = math.floor((vim.o.columns - width) / 2),
      border = "rounded",
      title = " lazygit ",
      title_pos = "center",
    })
    vim.fn.jobstart({ "lazygit" }, {
      term = true,
      cwd = cwd,
      env = { LG_CONFIG_FILE = config_files() },
      on_exit = function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, true)
        end
        if vim.api.nvim_buf_is_valid(buf) then
          vim.api.nvim_buf_delete(buf, { force = true })
        end
        vim.cmd.checktime()
      end,
    })
    vim.cmd.startinsert()
  end

  vim.keymap.set("n", "<leader>gg", open_lazygit, { desc = "Open lazygit" })
  require("which-key").add({ { "<leader>g", group = "Git" } })
end
