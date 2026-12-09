-- bash-language-server serves shell scripts. It runs shellcheck and shfmt when they are on PATH.
return {
  cmd = { "bash-language-server", "start" },
  filetypes = { "sh", "bash" },
  root_markers = { ".git" },
}
