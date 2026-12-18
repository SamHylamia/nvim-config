-- This file uses native LSP. Server configs live in lsp/<name>.lua, so no plugins are needed.
-- A server is enabled only if its binary is on PATH, so one config works on every machine.
local servers = { "ty", "ruff", "clangd", "bashls", "lua_ls", "just" }

for _, name in ipairs(servers) do
  local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
  if type(cmd) == "table" and vim.fn.executable(cmd[1]) == 1 then
    vim.lsp.enable(name)
  end
end

vim.diagnostic.config({
  virtual_text = true, -- Off by default since 0.11.
  severity_sort = true,
})

vim.opt.completeopt = { "menuone", "noselect", "popup" }

-- The completion menu takes the keys VS Code uses.
-- <Tab> and <S-Tab> select without inserting, <CR> accepts a selection and <Esc> closes the menu.
-- Without a menu, each key does what it always does.
local function map_menu_key(lhs, rhs)
  vim.keymap.set("i", lhs, rhs, { expr = true, replace_keycodes = true })
end
map_menu_key("<Tab>", function()
  return vim.fn.pumvisible() == 1 and "<Down>" or "<Tab>"
end)
map_menu_key("<S-Tab>", function()
  return vim.fn.pumvisible() == 1 and "<Up>" or "<S-Tab>"
end)
map_menu_key("<CR>", function()
  if vim.fn.pumvisible() == 0 then
    return "<CR>"
  end
  return vim.fn.complete_info({ "selected" }).selected ~= -1 and "<C-y>" or "<C-e><CR>"
end)
map_menu_key("<Esc>", function()
  return vim.fn.pumvisible() == 1 and "<C-e>" or "<Esc>"
end)

-- clangd falls back to LLVM style without a .clang-format file.
-- Format C and C++ only in projects that define a style, so other code keeps its own.
local function formats_on_save(client, buf)
  if client.name == "ruff" then
    return true
  end
  if client.name == "clangd" then
    return vim.fs.root(buf, { ".clang-format", "_clang-format" }) ~= nil
  end
  return false
end

local group = vim.api.nvim_create_augroup("config.lsp", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(args)
    local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end
    if formats_on_save(client, args.buf) then
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = group,
        buffer = args.buf,
        desc = "Format with " .. client.name,
        callback = function()
          vim.lsp.buf.format({ bufnr = args.buf, id = client.id })
        end,
      })
    end
  end,
})
