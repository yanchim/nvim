-- See https://go.dev/gopls/settings for available options.
---@type vim.lsp.Config
return {
  settings = {
    gopls = {
      usePlaceholders = true,
      semanticTokens = true,
      analyses = {
        unusedparams = true,
        nilness = true,
        unusedwrite = true,
      },
      staticcheck = true,
      gofumpt = true,
    },
  },
}
