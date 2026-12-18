-- claudecode.nvim lets a Claude Code session in another terminal connect to this Neovim.
-- Claude then sees the selection and open files, and shows its edits as diffs here.
-- Claude doesn't run inside Neovim, so the terminal and its mappings stay off.
if vim.fn.executable("claude") == 0 then
  return
end

vim.pack.add({
  { src = "https://github.com/coder/claudecode.nvim", version = vim.version.range("*") },
})

require("claudecode").setup({
  terminal = { provider = "none" },
})
