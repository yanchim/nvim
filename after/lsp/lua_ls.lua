---@type vim.lsp.Config
return {
  before_init = function(_, config)
    local root = config.root_dir
    if not root then return end
    for _, name in ipairs({ '.emmyrc.json', '.emmyrc.lua', '.luarc.json', '.luarc.jsonc' }) do
      if vim.uv.fs_stat(vim.fs.joinpath(root, name)) then
        config.settings = {}
        return
      end
    end
    local path = vim.uv.fs_realpath(root)
    if not path or path ~= vim.uv.fs_realpath(vim.fn.stdpath('config')) then return end

    config.settings = vim.tbl_deep_extend('force', config.settings or {}, {
      Lua = {
        runtime = { version = 'LuaJIT', path = { 'lua/?.lua', 'lua/?/init.lua' } },
        workspace = {
          checkThirdParty = false,
          library = {
            vim.env.VIMRUNTIME,
            '${3rd}/luv/library',
            vim.fs.joinpath(vim.fn.stdpath('data'), 'site', 'pack'),
            vim.api.nvim_get_runtime_file('lua/lspconfig', false)[1],
          },
        },
      },
    })
  end,
}
