-- Neovim bundles parsers for c, lua, markdown, vim and vimdoc.
-- nvim-treesitter compiles the rest, which needs the tree-sitter CLI and a C compiler.
-- Without them, those languages keep regex highlighting.
vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("config.treesitter.update", { clear = true }),
  desc = "Rebuild parsers after nvim-treesitter updates",
  callback = function(ev)
    if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
      vim.cmd("TSUpdate")
    end
  end,
})

vim.pack.add({ { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" } })

local parsers = { "python", "bash", "cpp" }

local can_build = vim.fn.executable("tree-sitter") == 1 and vim.fn.executable("cc") == 1
if can_build then
  require("nvim-treesitter").install(parsers)
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("config.treesitter", { clear = true }),
  desc = "Start Treesitter highlighting when a parser exists",
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})

-- bootstrap.sh reads this list to install parsers before the first real start.
return { parsers = parsers }
