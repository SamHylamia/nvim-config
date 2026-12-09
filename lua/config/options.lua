-- Set the leader before any mapping uses it.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.o.number = true
vim.o.relativenumber = true
vim.o.cursorline = true -- Shade the cursor line and highlight its number.
vim.o.signcolumn = "yes" -- Keep the gutter fixed so diagnostics don't shift text.
vim.o.scrolloff = 8

vim.o.expandtab = true -- Filetype plugins and .editorconfig override these per language.
vim.o.shiftwidth = 4
vim.o.tabstop = 4

vim.o.ignorecase = true
vim.o.smartcase = true

vim.o.splitright = true
vim.o.splitbelow = true

vim.o.undofile = true -- Keep undo history across sessions.

vim.o.list = true -- Show tabs and trailing spaces.
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Use the system clipboard. lua/config/clipboard.lua picks how to reach it.
vim.o.clipboard = "unnamedplus"
