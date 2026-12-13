local api = vim.api
local function expect(ok, message)
  if not ok then error(message or 'Check failed', 2) end
end

local function mapping(key) return vim.fn.maparg('<Leader>l' .. key, 'n', false, true).callback end

local function check_lsp()
  local snippets = vim.lsp.get_clients({ name = 'mini.snippets', bufnr = 0 })[1]
  if not snippets then error('Missing snippet client') end
  expect(not mapping('q') and not mapping('d'))
  expect(vim.bo.omnifunc == 'v:lua.MiniCompletion.completefunc_lsp')

  -- Give the clients different capabilities to test mappings when one detaches.
  local function attach(name, definitions)
    local id = vim.lsp.start({
      name = name,
      cmd = function(dispatchers)
        local rpc = {
          request = function(method, _, reply)
            if method == 'initialize' then
              reply(nil, { capabilities = { hoverProvider = true, definitionProvider = definitions } })
            elseif method == 'shutdown' then
              reply(nil, nil)
            end
            return true, 1
          end,
          notify = function(method)
            if method == 'exit' then dispatchers.on_exit(0, 0) end
            return true
          end,
          is_closing = function() return false end,
          terminate = function() end,
        }
        return rpc --[[@as vim.lsp.rpc.Client]]
      end,
    })
    if not id then error('Could not start ' .. name) end
    expect(vim.wait(1000, function() return #vim.lsp.get_clients({ id = id, bufnr = 0 }) == 1 end))
    return id
  end

  local first = attach('test-definitions', true)
  expect(mapping('n') == vim.lsp.buf.rename, 'Mappings must survive changes in server capabilities')
  attach('test-hover', false)
  expect(mapping('d') == vim.lsp.buf.definition and mapping('k'))
  vim.lsp.buf_detach_client(0, first)
  expect(mapping('d') and mapping('k'), 'LSP mappings disappeared before the last server detached')
  local previous = vim.lsp.get_clients({ name = 'test-hover' })[1]
  mapping('R')()
  expect(
    vim.wait(1000, function()
      local current = vim.lsp.get_clients({ name = 'test-hover', bufnr = 0 })[1]
      return current and current ~= previous and mapping('k') ~= nil
    end),
    'Restart did not reattach the server'
  )
  mapping('q')()
  expect(vim.wait(1000, function() return not mapping('q') and not mapping('k') end))
  expect(not mapping('d') and not mapping('n'))
  expect(not snippets:is_stopped())
end

local function check_lua_workspace()
  for name, key in pairs({ emmylua_ls = 'emmylua', lua_ls = 'Lua' }) do
    local server = vim.lsp.config[name]
    local before_init = server and server.before_init
    if type(before_init) ~= 'function' then error('Missing workspace settings for ' .. name) end
    local function settings(root)
      local config = { root_dir = root, settings = {} }
      before_init({ capabilities = {} }, config)
      return config.settings[key] or {}
    end
    local editor = settings(vim.fn.stdpath('config'))
    expect(editor.runtime.version == 'LuaJIT' and #editor.workspace.library > 0, name)
    local other = settings(vim.fn.tempname())
    expect(not other.workspace and not other.runtime, name)
  end
end

local function check_snippets()
  local snippets = require('mini.snippets')
  local root = vim.fn.stdpath('config')
  local files = vim.fn.globpath(root, 'after/snippets/**/*.json', false, true)
  table.insert(files, vim.fs.joinpath(root, 'snippets', 'global.json'))
  for _, file in ipairs(files) do
    local items = vim.json.decode(table.concat(vim.fn.readfile(file), '\n'))
    for name, item in pairs(items) do
      local label = file .. ' / ' .. name
      local prefixes = type(item.prefix) == 'table' and item.prefix or { item.prefix }
      expect(#prefixes > 0, 'Missing prefix for ' .. label)
      for _, prefix in ipairs(prefixes) do
        expect(type(prefix) == 'string' and prefix:find('%S'), 'Invalid prefix for ' .. label)
      end
      expect(type(item.description) == 'string' and item.description:find('%S'), 'Missing description for ' .. label)
      snippets.parse(item.body)
    end
  end

  local function snippet(lang, prefix)
    local context = { buf_id = api.nvim_get_current_buf(), lang = lang }
    local items = snippets.default_prepare(snippets.config.snippets, { context = context })
    local item = vim.iter(items):find(function(candidate) return candidate.prefix == prefix end)
    if not item then error(('Missing %s snippet in %s'):format(prefix, lang)) end
    return item.body
  end
  local prefixes = {
    cs = 'cw',
    c_sharp = 'cw',
    sh = 'bang',
    bash = 'bang',
    zsh = 'bang',
    markdown_inline = 'h1',
    org = 'htmlwidth',
    javascriptreact = 'useeffect',
    typescriptreact = 'useeffect',
    tsx = 'useeffect',
  }
  for lang, prefix in pairs(prefixes) do
    snippet(lang, prefix)
  end

  -- Test both language names because the Bash parser also handles POSIX shell scripts.
  vim.cmd('noautocmd setlocal filetype=sh')
  for _, lang in ipairs({ 'sh', 'bash' }) do
    vim.b.is_bash = nil
    expect(snippet(lang, 'if'):find('if [ ', 1, true))
    expect(snippet(lang, 'for'):find('while [ ', 1, true))
    vim.b.is_bash = 1
    expect(snippet(lang, 'if'):find('if [[ ', 1, true))
    expect(snippet(lang, 'for'):find('for ((', 1, true))
  end
  vim.b.is_bash = nil
end

local function check_formatters()
  local conform = require('conform')
  local formatters = conform.formatters_by_ft
  expect(not formatters['*'] and not formatters._, 'Unexpected global or fallback formatter')
  for ft, expected in pairs({
    markdown = { 'oxfmt' },
    go = { 'gofmt', 'golangci-lint' },
    cs = { 'csharpier' },
  }) do
    expect(vim.deep_equal(formatters[ft], expected), ft)
  end
  vim.cmd('noautocmd setlocal filetype=sh')
  expect(#conform.list_formatters(0) == 0, 'Formatting could strip whitespace in heredocs')
end

local function check_keymaps()
  local function mapped(lhs, mode) return vim.fn.maparg(lhs, mode or 'n', false, true) end
  for key, alias in pairs({ ['0'] = ',sq', ['1'] = ',oo', ['2'] = ',sa', ['3'] = ',sd' }) do
    local first, second = mapped('<C-X>' .. key), mapped(alias)
    expect(
      first.rhs and first.rhs == second.rhs and first.desc and first.desc == second.desc,
      'Mismatched window mapping ' .. alias
    )
  end
  local file, cwd = mapped('<C-X><C-F>'), mapped('<Leader>sf')
  expect(file.desc and cwd.desc and file.desc ~= cwd.desc, 'File search scopes need distinct labels')
  expect(mapped('<Leader>sr', 'x').callback == require('grug-far').with_visual_selection, 'Missing visual search')
  expect(vim.tbl_isempty(mapped('<Leader>sr', 's')), 'Search mapping overrides Select mode')
  expect(mapped('S', 'x').desc and mapped('yss').desc, 'Missing surround descriptions')
end

local function check_files()
  local files = require('mini.files')
  local root = vim.fs.normalize(vim.fn.stdpath('config'))
  api.nvim_set_current_buf(api.nvim_create_buf(true, false))
  api.nvim_buf_set_name(0, vim.fs.joinpath(root, 'tests', 'not-created', 'new.lua'))
  vim.fn.maparg('<Leader>ff', 'n', false, true).callback()
  local state = files.get_explorer_state()
  expect(state and state.anchor == vim.fs.joinpath(root, 'tests'), 'Wrong explorer directory')
  expect(vim.fn.maparg('g.', 'n', false, true).desc, 'Missing hidden file toggle description')
  files.close()

  vim.fn.maparg('<Leader>bs', 'n', false, true).callback()
  local scratch = api.nvim_get_current_buf()
  local tabs = #api.nvim_list_tabpages()
  api.nvim_feedkeys(' tf', 'mx', false)
  expect(#api.nvim_list_tabpages() == tabs + 1 and api.nvim_get_current_buf() == scratch, 'Lost scratch buffer')
  vim.cmd.tabclose()
end

local function check_filetypes()
  -- Set the filetype before the buffer is visible to exercise `BufWinEnter`.
  local buf = api.nvim_create_buf(true, false)
  vim.bo[buf].filetype = 'vim'
  api.nvim_set_current_buf(buf)
  expect(vim.wo.foldmethod == 'expr' and vim.wo.foldexpr == vim.treesitter.foldexpr, 'No folds after BufWinEnter')
  vim.bo.filetype = 'text'
  expect(not vim.b.ts_highlight and vim.wo.foldmethod == 'indent', 'Stale Tree-sitter state')

  vim.bo.filetype = 'lua'
  api.nvim_buf_set_lines(buf, 0, -1, false, { 'value' })
  vim.cmd('normal gg0ysiwL')
  expect(vim.fn.getline(1) == 'function() value end', 'Lua surround add')
  vim.cmd('normal 0fvdsL')
  expect(vim.fn.getline(1) == 'value', 'Lua surround delete')
  local nested = "if ok then return 'end' end"
  api.nvim_buf_set_lines(buf, 0, -1, false, { 'function() ' .. nested .. ' end' })
  vim.cmd('normal 0fodsL')
  expect(vim.fn.getline(1) == nested, 'Lua surround matched the wrong end')
  vim.bo.filetype = 'text'
  expect(not vim.b.minisurround_config and vim.wo.foldmethod == 'indent', 'Stale Lua settings')

  vim.bo.filetype = 'vim'
  api.nvim_set_current_buf(api.nvim_create_buf(true, false))
  vim.bo[buf].filetype = 'text'
  api.nvim_set_current_buf(buf)
  expect(vim.wo.foldmethod == 'indent' and not vim.b.ts_highlight, 'Hidden buffer retained folds')
end

local function check_parser_install()
  -- Simulate installation so the `FileType` handler can run without downloading a parser.
  local ts = require('nvim-treesitter')
  local available, install, start = ts.get_available, ts.install, vim.treesitter.start
  local calls, started = {}, {}
  ts.get_available = function() return { 'testparser' } end
  ts.install = function()
    return { await = function(_, callback) table.insert(calls, callback) end }
  end
  vim.treesitter.start = function(buf) started[buf] = true end
  local function request()
    vim.cmd('noautocmd setlocal filetype=testparser')
    api.nvim_exec_autocmds('FileType', { group = 'ConfigTreesitter', pattern = 'testparser' })
  end
  local function finish(success)
    local done = false
    calls[#calls](nil, success)
    vim.schedule(function() done = true end)
    expect(vim.wait(1000, function() return done end))
  end
  local transient = api.nvim_create_buf(false, true)
  api.nvim_buf_call(transient, request)
  api.nvim_buf_delete(transient, { force = true })
  expect(#calls == 0, 'Temporary UI buffer triggered parser installation')
  request()
  finish(false)
  expect(vim.tbl_isempty(started))
  request()
  local stale = api.nvim_get_current_buf()
  vim.cmd('noautocmd setlocal filetype=text')
  api.nvim_set_current_buf(api.nvim_create_buf(true, false))
  expect(api.nvim_buf_is_loaded(stale) and stale ~= api.nvim_get_current_buf())
  request()
  expect(#calls == 2)
  finish(true)
  expect(not started[stale] and started[api.nvim_get_current_buf()])
  ts.get_available, ts.install, vim.treesitter.start = available, install, start
end

local function check()
  expect(vim.g.mapleader == ' ' and vim.g.maplocalleader == ',', 'Missing leader keys')
  expect(vim.o.undofile and vim.fn.maparg(',w', 'n', false, true).callback, 'Missing base settings')
  if vim.list_contains(vim.v.argv, '--noplugin') then
    expect(not package.loaded['mini.misc'] and vim.fn.exists(':Trim') == 0, 'Plugin setup ran with --noplugin')
    return
  end

  -- Opening a Lua file on the command line can trigger `FileType` before plugin setup.
  if vim.bo.filetype == 'lua' then
    expect(vim.b.ts_highlight and vim.wo.foldmethod == 'expr', 'Missed the initial Lua buffer')
    vim.cmd.enew()
  end

  -- Check the first `FileType` event before deferred setup, as with `-c` or `-S`.
  expect(vim.fn.maparg('<Leader>fe', 'n', false, true).callback == require('mini.files').open, 'Late explorer')
  vim.bo.filetype = 'vim'
  expect(vim.wo.foldmethod == 'expr' and vim.b.ts_highlight, 'Missed the first FileType event')
  vim.cmd.enew()
  local comment_line = vim.fn.maparg('gcc', 'n', false, true).callback
  local ready = false
  require('mini.misc').safely('later', function() ready = true end)
  expect(vim.wait(3000, function() return ready end), 'Deferred setup did not finish')
  expect(comment_line and vim.fn.maparg('gcc', 'n', false, true).callback == comment_line, 'Replaced native gcc')
  expect(vim.fn.exists(':Trim') == 2 and vim.fn.exists(':TSUpdate') == 2)
  expect(vim.lsp.is_enabled('emmylua_ls'), 'Missing LSP setup')
  expect(
    vim.fn.maparg('<Leader>bb', 'n', false, true).callback == require('mini.pick').builtin.buffers,
    'Missing picker'
  )
  check_keymaps()
  check_lsp()
  check_lua_workspace()
  check_snippets()
  check_formatters()
  check_parser_install()
  check_files()
  check_filetypes()
  for _, msg in ipairs(require('mini.notify').get_all()) do
    expect(msg.level ~= 'ERROR' and not msg.msg:find('Error during safe execution', 1, true), msg.msg)
  end
end

local ok, err = xpcall(check, debug.traceback)
if not ok then
  print(err)
  vim.cmd('cquit 1')
end
print('Neovim configuration checks passed')
