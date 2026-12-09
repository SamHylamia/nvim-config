-- The colorscheme, statusline and key hints.
-- Icons need a Nerd Font in the local terminal. SSH sessions use the local font too.
vim.pack.add({
  "https://github.com/nvim-tree/nvim-web-devicons",
  "https://github.com/folke/tokyonight.nvim",
  "https://github.com/nvim-lualine/lualine.nvim",
  "https://github.com/folke/which-key.nvim",
})

vim.cmd.colorscheme("tokyonight")

require("lualine").setup({})
vim.o.showmode = false -- lualine shows the mode.

require("which-key").setup({})
