local function get_luv_library()
  local executable = vim.uv.fs_realpath(vim.fn.exepath('lua-language-server'))
  if not executable then return end

  local install_dir = vim.fs.dirname(vim.fs.dirname(executable))
  local candidates = {
    vim.fs.joinpath(install_dir, 'libexec', 'meta', '3rd', 'luv', 'library'),
    vim.fs.joinpath(install_dir, 'meta', '3rd', 'luv', 'library'),
  }
  for _, library in ipairs(candidates) do
    if vim.uv.fs_stat(library) then return library end
  end
end

local function libraries()
  local runtime = vim.env.VIMRUNTIME --[[@as string]]
  local paths = { vim.fs.joinpath(runtime, 'lua') }
  local luv = get_luv_library()
  if luv then table.insert(paths, luv) end

  -- Scan plugin roots so EmmyLua can resolve modules before the plugins load.
  local site_pack = vim.fs.joinpath(vim.fn.stdpath('data'), 'site', 'pack')
  for _, kind in ipairs({ 'start', 'opt' }) do
    local pattern = vim.fs.joinpath(site_pack, '*', kind, '*')
    for _, library in ipairs(vim.fn.glob(pattern, false, true)) do
      if vim.uv.fs_stat(vim.fs.joinpath(library, 'lua')) then table.insert(paths, library) end
    end
  end
  return paths
end

---@type vim.lsp.Config
return {
  before_init = function(params, config)
    -- File watchers can trigger `EMFILE` on macOS even in small workspaces.
    local workspace = params.capabilities.workspace
    if vim.fn.has('mac') == 1 and workspace and workspace.didChangeWatchedFiles then
      workspace.didChangeWatchedFiles.dynamicRegistration = false
    end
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
      emmylua = {
        runtime = {
          version = 'LuaJIT',
          requirePattern = { '?.lua', '?/init.lua', 'lua/?.lua', 'lua/?/init.lua' },
        },
        diagnostics = { globals = { 'vim' } },
        workspace = { library = libraries() },
      },
    })
  end,
}
