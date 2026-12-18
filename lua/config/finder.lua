-- fzf-lua finds files, text, symbols and more. It needs the fzf binary on PATH.
if vim.fn.executable("fzf") == 0 then
  return
end

vim.pack.add({ "https://github.com/ibhagwan/fzf-lua" })

local fzf = require("fzf-lua")
fzf.setup({})
-- Pickers that use vim.ui.select, such as code actions, open in fzf-lua.
fzf.register_ui_select()

local function map(lhs, rhs, desc)
  vim.keymap.set("n", lhs, rhs, { desc = desc })
end

map("<leader>ff", fzf.files, "Find files")
map("<leader>fg", fzf.live_grep, "Grep project")
map("<leader>fb", fzf.buffers, "Find buffers")
map("<leader>fh", fzf.helptags, "Find help")
map("<leader>fd", fzf.diagnostics_document, "Find diagnostics")
map("<leader>fs", fzf.lsp_document_symbols, "Find symbols")
map("<leader>fr", fzf.resume, "Resume last search")

require("which-key").add({ { "<leader>f", group = "Find" } })
