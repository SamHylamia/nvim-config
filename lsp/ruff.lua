-- ruff is the Python linter and formatter from Astral.
return {
  cmd = { "ruff", "server" },
  filetypes = { "python" },
  root_markers = { "ruff.toml", ".ruff.toml", "pyproject.toml", ".git" },
  on_attach = function(client)
    client.server_capabilities.hoverProvider = false -- Let ty answer hover.
  end,
}
