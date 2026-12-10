local group = vim.api.nvim_create_augroup("config.autocmds", { clear = true })

vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  desc = "Highlight yanked text",
  callback = function()
    vim.hl.hl_op()
  end,
})

-- Pickers and language servers work from the current directory.
-- The directory browser sets `nvim ~/project` as the directory of its own buffer only.
-- Other buffers, such as the finder's window, keep the shell's directory and miss the project.
vim.api.nvim_create_autocmd("VimEnter", {
  group = group,
  desc = "Change into the directory given as the only argument",
  callback = function()
    local arg = vim.fn.argv(0)
    if vim.fn.argc() == 1 and vim.fn.isdirectory(arg) == 1 then
      vim.fn.chdir(arg)
    end
  end,
})
