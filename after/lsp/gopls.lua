-- settings for gopls can be found in https://go.dev/gopls/settings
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
