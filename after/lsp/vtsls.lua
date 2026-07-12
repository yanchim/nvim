local vue_language_server_path = (function()
  local root = vim.fn.system('npm root -g'):gsub('%s+$', '')
  if vim.v.shell_error ~= 0 or root == '' then
    vim.notify('npm root -g failed; @vue/language-server not found', vim.log.levels.WARN)
    return nil
  end
  return root .. '/@vue/language-server'
end)()

local vue_plugin = {
  name = '@vue/typescript-plugin',
  location = vue_language_server_path,
  languages = { 'vue' },
  configNamespace = 'typescript',
}

---@type vim.lsp.Config
return {
  settings = { vtsls = { tsserver = { globalPlugins = { vue_plugin } } } },
  filetypes = {
    'javascript',
    'javascriptreact',
    'typescript',
    'typescriptreact',
    'vue',
  },
}
