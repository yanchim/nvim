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

local workspace_library = {
  -- Neovim's Lua modules and type annotations.
  vim.fs.joinpath(vim.env.VIMRUNTIME, 'lua'),
}

local luv_library = get_luv_library()
if luv_library then table.insert(workspace_library, luv_library) end

-- Add every installed plugin as a separate library root. Combined with the
-- `lua/?.lua` require pattern below, this maps `lua/mini/pick.lua` to
-- `require('mini.pick')` while keeping inactive plugins available for types.
local site_pack = vim.fs.joinpath(vim.fn.stdpath('data'), 'site', 'pack')
for _, kind in ipairs({ 'start', 'opt' }) do
  local pattern = vim.fs.joinpath(site_pack, '*', kind, '*')
  for _, library in ipairs(vim.fn.glob(pattern, false, true)) do
    if vim.uv.fs_stat(vim.fs.joinpath(library, 'lua')) then table.insert(workspace_library, library) end
  end
end

---@type vim.lsp.Config
return {
  capabilities = {
    -- Watching the whole plugin directory can exceed macOS' file descriptor
    -- limit. The files are still indexed; only live filesystem watching is off.
    workspace = { didChangeWatchedFiles = { dynamicRegistration = false } },
  },
  on_init = function(client)
    -- If the workspace has its own emmylua_ls/lua_ls config file, defer to it.
    if client.workspace_folders then
      local path = client.workspace_folders[1].name
      if
        path ~= vim.fn.stdpath('config')
        and (vim.uv.fs_stat(path .. '/.emmyrc.json') or vim.uv.fs_stat(path .. '/.luarc.json'))
      then
        client.config.settings = {}
      end
    end
  end,
  on_attach = function(client)
    -- Reduce very long list of triggers for better 'mini.completion' experience
    client.server_capabilities.completionProvider.triggerCharacters = {
      '.',
      ':',
      '#',
      '(',
    }

    -- Use this function to define buffer-local mappings and behavior that depend
    -- on attached client or only makes sense if there is language server attached.
  end,
  settings = {
    emmylua = {
      -- Tell the server which Lua you're using (usually LuaJIT, for Neovim).
      runtime = {
        version = 'LuaJIT',
        requirePattern = {
          '?.lua',
          '?/init.lua',
          'lua/?.lua',
          'lua/?/init.lua',
        },
      },
      diagnostics = { globals = { 'vim' } },
      -- Make the server aware of Neovim runtime files.
      workspace = {
        library = workspace_library,
      },
    },
  },
}
