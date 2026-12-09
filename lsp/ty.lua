-- ty is the Python type checker and language server from Astral.
return {
  cmd = { "ty", "server" },
  filetypes = { "python" },
  root_markers = { "ty.toml", "pyproject.toml", "setup.py", ".git" },
}
