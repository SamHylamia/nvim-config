-- Add only mappings that Neovim lacks by default.
-- The LSP defaults (grn, gra, grr, gri, K, [d, ]d) are listed in AGENTS.md.
local map = vim.keymap.set

map("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
