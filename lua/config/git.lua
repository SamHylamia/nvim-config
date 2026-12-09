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
