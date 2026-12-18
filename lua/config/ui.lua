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

-- Indent guides: a bar at each indent level of leading spaces, one per shiftwidth.
-- listchars is window-local, so each window gets the guides for its buffer's shiftwidth.
local function update_indent_guides()
  local width = math.max(vim.fn.shiftwidth(), 1)
  vim.wo.listchars = vim.go.listchars .. ",leadmultispace:│" .. string.rep(" ", width - 1)
end

local indent_group = vim.api.nvim_create_augroup("config.ui.indent", { clear = true })
vim.api.nvim_create_autocmd("BufWinEnter", {
  group = indent_group,
  callback = update_indent_guides,
})
vim.api.nvim_create_autocmd("OptionSet", {
  group = indent_group,
  pattern = { "shiftwidth", "tabstop" },
  callback = update_indent_guides,
})
-- Filetype plugins and .editorconfig set shiftwidth after the buffer opens.
vim.api.nvim_create_autocmd("FileType", {
  group = indent_group,
  callback = function()
    vim.schedule(update_indent_guides)
  end,
})
