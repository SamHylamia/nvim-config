-- just-lsp serves justfiles.
return {
  cmd = { "just-lsp" },
  filetypes = { "just" },
  root_markers = { "justfile", ".justfile", "Justfile", ".git" },
}
