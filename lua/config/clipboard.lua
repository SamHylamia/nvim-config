-- Without a clipboard tool, Neovim copies through the terminal with OSC 52.
-- Chrome's Terminal and most SSH terminals accept OSC 52 copies but refuse clipboard reads.
-- So `p` pastes the last yank from a local cache instead of asking the terminal.
-- Paste text from other apps with the terminal's paste key.
-- On Baguette, wl-clipboard hangs, so it must not be installed there.
local function has_clipboard_tool()
  local has = function(bin)
    return vim.fn.executable(bin) == 1
  end
  local wayland = vim.env.WAYLAND_DISPLAY and has("wl-copy")
  local x11 = vim.env.DISPLAY and (has("xclip") or has("xsel"))
  return wayland or x11
end

if has_clipboard_tool() then
  return
end

local osc52 = require("vim.ui.clipboard.osc52")
local last = { ["+"] = { { "" }, "v" }, ["*"] = { { "" }, "v" } }

local function copy(reg)
  local send = osc52.copy(reg)
  return function(lines, regtype)
    last[reg] = { lines, regtype }
    send(lines)
  end
end

local function paste(reg)
  return function()
    return last[reg]
  end
end

vim.g.clipboard = {
  name = "OSC 52",
  copy = { ["+"] = copy("+"), ["*"] = copy("*") },
  paste = { ["+"] = paste("+"), ["*"] = paste("*") },
}
