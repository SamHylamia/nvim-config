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

-- Agents and git change files while they are open.
-- Neovim checks for changes only on some events, so check whenever the window or buffer changes.
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, {
  group = group,
  desc = "Reload files changed outside Neovim",
  callback = function()
    if vim.fn.getcmdwintype() == "" then
      vim.cmd.checktime()
    end
  end,
})

-- From `:help restore-cursor`.
-- Commit messages and rebase lists are new text each time, so they start at the top.
vim.api.nvim_create_autocmd("BufReadPre", {
  group = group,
  desc = "Restore the cursor position",
  callback = function(args)
    vim.api.nvim_create_autocmd("FileType", {
      buffer = args.buf,
      once = true,
      callback = function()
        local line = vim.api.nvim_buf_get_mark(args.buf, '"')[1]
        local filetype = vim.bo[args.buf].filetype
        if
          line >= 1
          and line <= vim.api.nvim_buf_line_count(args.buf)
          and not filetype:match("commit")
          and filetype ~= "gitrebase"
          and filetype ~= "xxd"
          and not vim.wo.diff
        then
          vim.cmd('normal! g`"')
        end
      end,
    })
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "gitcommit",
  desc = "Mark the line length limit and check spelling",
  callback = function()
    vim.opt_local.colorcolumn = "+1"
    vim.opt_local.spell = true
  end,
})
