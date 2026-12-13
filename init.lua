vim.g.mapleader = ' '
vim.g.maplocalleader = ','

-- Options ---------------------------------------------------------------------

vim.o.mouse = 'a'
vim.o.mousescroll = 'ver:25,hor:6'
vim.o.switchbuf = 'usetab'
vim.o.undofile = true
vim.o.shada = "'100,<50,s10,:1000,/100,@100,h"

-- Enable detection first so `:syntax enable` doesn't trigger `BufRead` during startup.
-- Run syntax rules before Tree-sitter so TypeScript keeps `$` and `#` in 'iskeyword'.
vim.cmd('filetype on')
if vim.fn.exists('syntax_on') ~= 1 then vim.cmd('syntax enable') end

-- Interface
vim.o.linebreak = true
vim.o.list = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.pumheight = 10
vim.o.pummaxwidth = 100
vim.o.ruler = false
vim.o.shortmess = 'CFOSWaco'
vim.o.showmode = false
vim.o.signcolumn = 'yes'
vim.o.splitbelow = true
vim.o.splitkeep = 'screen'
vim.o.splitright = true
vim.o.wrap = false
vim.o.cursorlineopt = 'screenline,number'

vim.o.fillchars = 'eob: ,fold:╌'
-- Two spaces in 'listchars' hide `^I` when 'list' is on.
vim.o.listchars = 'tab:  ,extends:>,precedes:<,nbsp:.'

-- Folding
vim.o.foldlevel = 99
vim.o.foldmethod = 'indent'
vim.o.foldnestmax = 10
vim.o.foldtext = ''

-- Editing
vim.o.expandtab = true
vim.o.formatoptions = 'rqnl1j'
vim.o.ignorecase = true
vim.o.infercase = true
vim.o.shiftwidth = 2
vim.o.smartcase = true
vim.o.smartindent = true
vim.o.spelloptions = 'camel'
vim.o.softtabstop = 2
vim.o.virtualedit = 'block'
vim.o.clipboard = 'unnamedplus'

vim.o.formatlistpat = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]

-- Built-in completion
vim.o.complete = '.,w,b,kspell'
vim.o.completeopt = 'menuone,noselect,fuzzy,nosort'
vim.o.completetimeout = 100

-- Autocommands ----------------------------------------------------------------

local options_group = vim.api.nvim_create_augroup('ConfigOptions', {})

-- Filetype plugins can restore the `c` and `o` flags in 'formatoptions'.
vim.api.nvim_create_autocmd('FileType', {
  group = options_group,
  callback = function() vim.cmd('setlocal formatoptions-=c formatoptions-=o') end,
  desc = 'Disable comment wrapping and continuation on o',
})

vim.api.nvim_create_autocmd('BufWritePre', {
  group = options_group,
  callback = function(ev)
    local dir = vim.fs.dirname(ev.file)
    local force = vim.v.cmdbang == 1
    if
      vim.fn.isdirectory(dir) == 0
      and (force or vim.fn.confirm('"' .. dir .. '" does not exist. Create?', '&Yes\n&No') == 1)
    then
      vim.fs.mkdir(dir, { parents = true })
    end
  end,
  desc = 'Create missing directories before saving',
})

-- Platform settings -----------------------------------------------------------

-- Neovide
if vim.g.neovide then
  local function set_ime(ev) vim.g.neovide_input_ime = ev.event:match('Enter$') ~= nil end
  vim.api.nvim_create_autocmd({ 'InsertEnter', 'InsertLeave' }, {
    group = options_group,
    callback = set_ime,
    desc = 'Enable the input method in Insert mode',
  })
  vim.api.nvim_create_autocmd({ 'CmdlineEnter', 'CmdlineLeave' }, {
    group = options_group,
    pattern = '[/\\?]',
    callback = set_ime,
    desc = 'Enable the input method during searches',
  })
  vim.g.neovide_input_macos_option_key_is_meta = 'only_left'
end

-- PowerShell
local function setup_powershell()
  -- Prefer `pwsh` and fall back to Windows PowerShell 5.1.
  local shell
  if vim.fn.executable('pwsh') == 1 then
    shell = 'pwsh'
  elseif vim.fn.executable('powershell') == 1 then
    shell = 'powershell'
  else
    return
  end

  local flags = {
    '-NoLogo',
    '-NonInteractive',
    '-ExecutionPolicy RemoteSigned',
    '-Command',
    [=[[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();]=],
    [=[$PSDefaultParameterValues['Out-File:Encoding']='utf8';]=],
  }
  -- PowerShell versions before 7.2 lack `$PSStyle`.
  if shell == 'pwsh' then
    table.insert(flags, [[if (Test-Path variable:PSStyle) { $PSStyle.OutputRendering = 'PlainText' };]])
  end

  vim.o.shell = shell
  vim.o.shellcmdflag = table.concat(flags, ' ')
  -- `Out-File` supports UTF-8 on both editions without an external `tee.exe`.
  vim.o.shellredir = '2>&1 | ForEach-Object { "$_" } | Out-File %s; exit $LastExitCode'
  vim.o.shellpipe = '2>&1 | ForEach-Object { "$_" | Out-Host; "$_" } | Out-File %s; exit $LastExitCode'
  vim.o.shellquote = ''
  vim.o.shellxquote = ''
end

if vim.fn.has('win32') == 1 then setup_powershell() end

-- Keymaps ---------------------------------------------------------------------

-- Paste characterwise yanks on their own line, as in `yiw]p`.
vim.keymap.set('n', '[p', '<Cmd>exe "iput! " . v:register<CR>', { desc = 'Paste above' })
vim.keymap.set('n', ']p', '<Cmd>exe "iput "  . v:register<CR>', { desc = 'Paste below' })

vim.keymap.set({ 'i', 'n', 'x' }, '<C-X><C-Q>', vim.cmd.quitall, { desc = 'Quit Neovim' })
vim.keymap.set(
  { 'i', 'n', 'x' },
  '<C-X><C-R>',
  function() vim.bo.readonly = not vim.bo.readonly end,
  { desc = 'Toggle read-only mode' }
)
vim.keymap.set({ 'i', 'n', 'x' }, '<C-X><C-S>', vim.cmd.update, { desc = 'Save buffer if modified' })

vim.keymap.set('n', '<LocalLeader>w', vim.cmd.write, { desc = 'Save buffer' })
vim.keymap.set(
  'n',
  '<LocalLeader>cd',
  function() vim.cmd.tcd('%:h') end,
  { desc = "Use current file's directory for this tab" }
)
vim.keymap.set('n', '<LocalLeader>dd', function() vim.cmd('verbose pwd') end, { desc = 'Show working directory' })

-- Quickfix and location lists
local function toggle_quickfix()
  local winid = vim.fn.getqflist({ winid = 0 }).winid
  vim.cmd(winid ~= 0 and 'cclose' or 'copen')
end

local function toggle_locations()
  local winid = vim.fn.getloclist(0, { winid = 0 }).winid
  vim.cmd(winid ~= 0 and 'lclose' or 'lopen')
end

vim.keymap.set('n', '<LocalLeader>xq', toggle_quickfix, { desc = 'Toggle quickfix list' })
vim.keymap.set('n', '<LocalLeader>xQ', toggle_locations, { desc = 'Toggle location list' })

vim.keymap.set('n', '<LocalLeader>xd', vim.diagnostic.open_float, { desc = 'Show diagnostics on current line' })
vim.keymap.set('n', '<LocalLeader>xg', vim.cmd.edit, { desc = 'Reload current file' })
vim.keymap.set('n', '<LocalLeader>xG', vim.cmd.checktime, { desc = 'Check for external file changes' })

-- Buffers
vim.keymap.set('n', '<Leader>ba', '<Cmd>b#<CR>', { desc = 'Switch to alternate buffer' })
vim.keymap.set(
  'n',
  '<Leader>bs',
  function() vim.api.nvim_win_set_buf(0, vim.api.nvim_create_buf(true, true)) end,
  { desc = 'Create scratch buffer' }
)

-- Windows
vim.keymap.set('n', { '<C-X>0', '<LocalLeader>sq' }, '<C-W>q', { desc = 'Close current window' })
vim.keymap.set('n', { '<C-X>1', '<LocalLeader>oo' }, '<C-W>o', { desc = 'Close other windows' })
vim.keymap.set('n', { '<C-X>2', '<LocalLeader>sa' }, '<C-W>s', { desc = 'Split window below' })
vim.keymap.set('n', { '<C-X>3', '<LocalLeader>sd' }, '<C-W>v', { desc = 'Split window right' })
vim.keymap.set('n', '<C-X>o', '<C-W><C-W>', { desc = 'Go to next window' })

-- Tab pages
vim.keymap.set('n', '<Leader>to', vim.cmd.tabnew, { desc = 'Open new tab' })
vim.keymap.set('n', '<Leader>tx', vim.cmd.tabclose, { desc = 'Close current tab' })
vim.keymap.set('n', '<Leader>tn', vim.cmd.tabnext, { desc = 'Go to next tab' })
vim.keymap.set('n', '<Leader>tp', vim.cmd.tabprevious, { desc = 'Go to previous tab' })
vim.keymap.set('n', '<Leader>tf', '<Cmd>tab split<CR>', { desc = 'Open current buffer in new tab' })
vim.keymap.set('n', '<Leader>tt', '<Cmd>tab terminal<CR>', { desc = 'Open terminal in new tab' })

vim.keymap.set('n', '<Leader>th', '<Cmd>tabmove -<CR>', { desc = 'Move tab left' })
vim.keymap.set('n', '<Leader>tl', '<Cmd>tabmove +<CR>', { desc = 'Move tab right' })
vim.keymap.set('n', '<Leader>ta', '<Cmd>tabmove 0<CR>', { desc = 'Move tab to start' })
vim.keymap.set('n', '<Leader>te', '<Cmd>tabmove $<CR>', { desc = 'Move tab to end' })

-- Readline-style navigation
vim.keymap.set({ 'c', 'i' }, '<C-A>', '<Home>', { desc = 'Move to beginning of line' })
vim.keymap.set({ 'c', 'i' }, '<C-E>', '<End>', { desc = 'Move to end of line' })
vim.keymap.set({ 'c', 'i' }, '<C-D>', '<Delete>', { desc = 'Delete character' })
vim.keymap.set('c', '<C-F>', '<Right>', { desc = 'Move forward one character' })
vim.keymap.set('c', '<C-B>', '<Left>', { desc = 'Move back one character' })
vim.keymap.set('c', '<C-O>', '<C-F>', { desc = 'Open command-line window' })
vim.keymap.set('i', '<C-N>', '<Down>', { desc = 'Move to next line' })
vim.keymap.set('i', '<C-P>', '<Up>', { desc = 'Move to previous line' })

vim.keymap.set('t', 'jk', '<C-\\><C-N>', { desc = 'Enter terminal normal mode' })

-- Plugin setup ----------------------------------------------------------------

if not vim.o.loadplugins then return end

vim.pack.add({ 'https://github.com/nvim-mini/mini.nvim' })
local misc = require('mini.misc')
local safely = misc.safely

-- Interface plugins -----------------------------------------------------------

safely(
  'now',
  function()
    require('mini.basics').setup({
      options = { basic = false },
      mappings = { basic = false },
    })
  end
)

safely('now', function()
  local icons = require('mini.icons')

  local ext3_blocklist = { scm = true, txt = true, yml = true }
  local ext4_blocklist = { json = true, yaml = true }

  icons.setup({
    use_file_extension = function(ext, _) return not (ext3_blocklist[ext:sub(-3)] or ext4_blocklist[ext:sub(-4)]) end,
  })
end)

safely('later', function()
  local icons = require('mini.icons')
  icons.mock_nvim_web_devicons()
  icons.tweak_lsp_kind()
end)

safely('now', function()
  local notify = require('mini.notify')
  notify.setup()
  vim.keymap.set('n', '<Leader>un', notify.clear, { desc = 'Clear notifications' })
  vim.keymap.set('n', '<Leader>vl', notify.show_history, { desc = 'Show notification history' })
end)

safely('now', function()
  local statusline = require('mini.statusline')

  statusline.setup({
    use_icons = false,
    content = {
      active = function()
        local mode, mode_hl = statusline.section_mode({ trunc_width = 120 })
        local diff = statusline.section_diff({ trunc_width = 75 }):gsub('^Diff ', '', 1)
        local lsp = statusline.section_lsp({ trunc_width = 75 }):gsub('^LSP ', '', 1)
        local diagnostics = statusline.section_diagnostics({ trunc_width = 75 }):gsub('^Diag ', '', 1)
        local filename = vim.bo.buftype == 'terminal' and '%t' or '%f%m%r'
        local fileinfo = statusline.section_fileinfo({ trunc_width = 120 })
        local location = statusline.section_location({ trunc_width = 75 })
        local search = statusline.section_searchcount({ trunc_width = 75 })

        return statusline.combine_groups({
          { hl = mode_hl, strings = { mode } },
          { hl = 'MiniStatuslineDevinfo', strings = { diff, diagnostics, lsp } },
          '%<', -- Truncate here when space runs out.
          { hl = 'MiniStatuslineFilename', strings = { filename } },
          '%=', -- Align the remaining sections to the right.
          { hl = 'MiniStatuslineFileinfo', strings = { fileinfo } },
          { hl = mode_hl, strings = { search, location } },
        })
      end,
    },
  })
end)

-- File explorer and cursor restoration ----------------------------------------

safely('now', function()
  local files = require('mini.files')
  files.setup({
    windows = { preview = true },
  })
  vim.keymap.set('n', '<Leader>fe', files.open, { desc = 'Explore working directory' })
  vim.keymap.set('n', '<Leader>ff', function()
    local path = vim.api.nvim_buf_get_name(0)
    if vim.bo.buftype ~= '' or path == '' then return files.open() end
    if vim.fn.filereadable(path) == 1 then return files.open(path) end
    for dir in vim.fs.parents(path) do
      if vim.fn.isdirectory(dir) == 1 then return files.open(dir) end
    end
    files.open()
  end, { desc = "Explore current file's directory" })

  local show_dotfiles = true
  local function filter_show(_) return true end
  local function filter_hide(fs_entry) return not vim.startswith(fs_entry.name, '.') end

  local function toggle_dotfiles()
    show_dotfiles = not show_dotfiles
    local new_filter = show_dotfiles and filter_show or filter_hide
    files.refresh({ content = { filter = new_filter } })
  end

  vim.api.nvim_create_autocmd('User', {
    group = vim.api.nvim_create_augroup('ConfigFiles', {}),
    pattern = 'MiniFilesBufferCreate',
    callback = function(ev)
      vim.keymap.set('n', 'g.', toggle_dotfiles, { buf = ev.data.buf_id, desc = 'Toggle hidden files' })
    end,
    desc = 'Map the hidden file toggle in the explorer',
  })
end)

safely('now', function()
  misc.setup()
  misc.setup_restore_cursor()
  misc.setup_termbg_sync()
end)

-- Tree-sitter -----------------------------------------------------------------

-- Register `FileType` early because `-S` and `-c` can open files before deferred setup.
safely('now', function()
  vim.pack.add({
    'https://github.com/nvim-treesitter/nvim-treesitter',
    'https://github.com/nvim-treesitter/nvim-treesitter-context',
  })

  local treesitter = require('nvim-treesitter')
  local group = vim.api.nvim_create_augroup('ConfigTreesitter', {})
  ---@type table<string, table<integer, boolean>?>
  local pending = {}
  local available

  vim.api.nvim_create_autocmd('PackChanged', {
    group = group,
    callback = function(ev)
      if ev.data.spec.name ~= 'nvim-treesitter' or ev.data.kind ~= 'update' then return end
      treesitter.update():await(vim.schedule_wrap(function(err, success)
        available = nil
        if err or not success then vim.notify('Tree-sitter parser update failed', vim.log.levels.WARN) end
      end))
    end,
    desc = 'Update parsers after updating nvim-treesitter',
  })

  -- Fold settings belong to each window, but a parser can finish installing while the buffer is hidden.
  local function update_folds(buf)
    local enabled = vim.b[buf].config_ts_folds
    if enabled == nil then return end
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      local wo = vim.wo[win][0]
      -- A built-in ftplugin may have already changed 'foldexpr'.
      local expr = wo.foldexpr
      local managed = expr == vim.treesitter.foldexpr
        or expr == 'v:lua.vim.treesitter.foldexpr()'
        or expr == vim.go.foldexpr
      if enabled and not wo.diff and (wo.foldmethod == 'indent' or (wo.foldmethod == 'expr' and managed)) then
        wo.foldexpr = vim.treesitter.foldexpr
        wo.foldmethod = 'expr'
      elseif not enabled and managed then
        if expr == vim.treesitter.foldexpr then wo.foldexpr = vim.go.foldexpr end
        if wo.foldmethod == 'expr' then wo.foldmethod = vim.go.foldmethod end
      end
    end
  end

  vim.api.nvim_create_autocmd('BufWinEnter', {
    group = group,
    callback = function(ev) update_folds(ev.buf) end,
    desc = 'Apply Tree-sitter folds when a buffer becomes visible',
  })

  local function start(buf, lang)
    local b = vim.b[buf]
    if not b.ts_highlight then
      vim.treesitter.start(buf, lang)
      b.undo_ftplugin = (b.undo_ftplugin or '') .. '\ncall v:lua.vim.treesitter.stop()'
    end
    -- Some bundled parsers have highlighting queries only.
    if vim.treesitter.query.get(lang, 'indents') then
      vim.bo[buf].indentexpr = treesitter.indentexpr
      b.undo_indent = (b.undo_indent or '') .. '\nsetlocal indentexpr<'
    end
    if vim.treesitter.query.get(lang, 'folds') then
      b.config_ts_folds = true
      update_folds(buf)
    end
  end

  local function enable(buf, lang)
    local ok, err = pcall(start, buf, lang)
    if not ok then vim.notify(('Tree-sitter (%s): %s'):format(lang, err), vim.log.levels.WARN) end
  end

  local function install(buf, lang)
    -- Transient UI buffers such as MiniNotify should not trigger parser installation.
    if vim.bo[buf].buftype == 'nofile' and not vim.bo[buf].buflisted then return end
    if pending[lang] then
      pending[lang][buf] = true
      return
    end
    -- Cache the list because `get_available()` fires `TSUpdate` on every call.
    available = available or treesitter.get_available()
    if not vim.list_contains(available, lang) then return end

    local buffers = { [buf] = true }
    pending[lang] = buffers
    vim.notify('Installing Tree-sitter parser for ' .. lang)
    treesitter.install({ lang }):await(vim.schedule_wrap(function(err, success)
      pending[lang] = nil
      if err or not success then
        vim.notify('Tree-sitter parser installation failed for ' .. lang, vim.log.levels.WARN)
        return
      end
      for id in pairs(buffers) do
        if vim.api.nvim_buf_is_loaded(id) and vim.treesitter.language.get_lang(vim.bo[id].filetype) == lang then
          enable(id, lang)
        end
      end
    end))
  end

  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    callback = function(ev)
      local b = vim.b[ev.buf]
      if b.config_ts_folds then
        -- `false` clears saved folds on the next `BufWinEnter`. `nil` leaves them alone.
        b.config_ts_folds = false
        update_folds(ev.buf)
      end
      local lang = vim.treesitter.language.get_lang(ev.match)
      if not lang or not lang:match('^[%w_]+$') then return end
      local ok, loaded, err = pcall(vim.treesitter.language.add, lang)
      if not ok then
        vim.notify(tostring(loaded), vim.log.levels.WARN)
      elseif loaded then
        enable(ev.buf, lang)
      elseif vim.api.nvim_get_runtime_file('parser/' .. lang .. '.*', false)[1] then
        vim.notify(err or 'Cannot load parser for ' .. lang, vim.log.levels.WARN)
      else
        install(ev.buf, lang)
      end
    end,
    desc = 'Enable Tree-sitter or install a missing parser',
  })

  vim.keymap.set(
    'n',
    '<Leader>cc',
    function() require('treesitter-context').go_to_context(vim.v.count1) end,
    { desc = 'Jump to enclosing context' }
  )
end)

-- LSP completion --------------------------------------------------------------

safely('now', function()
  local completion = require('mini.completion')

  local process_items_opts = { kind_priority = { Text = -1, Snippet = 99 } }
  local function process_items(items, base) return completion.default_process_items(items, base, process_items_opts) end

  completion.setup({
    mappings = { scroll_down = '', scroll_up = '' },
    lsp_completion = {
      source_func = 'omnifunc',
      auto_setup = false,
      process_items = process_items,
    },
  })

  -- Keep Readline-style cursor movement when there is no completion window to scroll.
  vim.keymap.set(
    'i',
    '<C-F>',
    function() return completion.scroll('down') and '' or '<Right>' end,
    { expr = true, desc = 'Scroll completion down or move right' }
  )
  vim.keymap.set(
    'i',
    '<C-B>',
    function() return completion.scroll('up') and '' or '<Left>' end,
    { expr = true, desc = 'Scroll completion up or move left' }
  )

  vim.lsp.config('*', { capabilities = completion.get_lsp_capabilities() })
  -- A filetype change can reset 'omnifunc' while the snippet client stays attached.
  vim.api.nvim_create_autocmd({ 'LspAttach', 'FileType' }, {
    group = vim.api.nvim_create_augroup('ConfigCompletion', {}),
    callback = function(ev)
      local clients = vim.lsp.get_clients({ bufnr = ev.buf, method = 'textDocument/completion' })
      if #clients == 0 then return end
      vim.bo[ev.buf].omnifunc = 'v:lua.MiniCompletion.completefunc_lsp'
    end,
    desc = 'Enable LSP completion for supported buffers',
  })
end)

-- Language servers ------------------------------------------------------------

safely('now', function()
  local function servers(buf, exclude)
    return vim.tbl_filter(
      function(client) return client.id ~= exclude and client.name ~= 'mini.snippets' end,
      vim.lsp.get_clients({ bufnr = buf })
    )
  end

  local function manage(action)
    return function()
      for _, client in ipairs(servers(0)) do
        -- Limit the wait for explicit stops and restarts because EmmyLua can hang during shutdown.
        local timeout = client.name == 'emmylua_ls' and 3000 or client.exit_timeout
        if action == 'stop' then
          client:stop(timeout)
        else
          -- Restart only this client because other workspaces can use the same server name.
          client:_restart(timeout)
        end
      end
    end
  end

  local function picker(scope)
    return function()
      local ok, extra = pcall(require, 'mini.extra')
      if not ok then return vim.lsp.buf[scope]() end
      extra.pickers.lsp({ scope = scope })
    end
  end

  local mappings = {
    q = { manage('stop'), 'Stop language servers' },
    R = { manage('restart'), 'Restart language servers' },
    a = { vim.lsp.buf.code_action, 'Show code actions' },
    h = { vim.lsp.buf.signature_help, 'Show signature help' },
    k = { vim.lsp.buf.hover, 'Show hover documentation' },
    n = { vim.lsp.buf.rename, 'Rename symbol' },
    -- Built-in jumps respect 'switchbuf' and reuse tabs that already show the target.
    D = { vim.lsp.buf.declaration, 'Go to declaration' },
    d = { vim.lsp.buf.definition, 'Go to definition' },
    t = { vim.lsp.buf.type_definition, 'Go to type definition' },
    i = { picker('implementation'), 'Find implementations' },
    r = { picker('references'), 'Find references' },
    S = { picker('workspace_symbol'), 'Find workspace symbols' },
    s = { picker('document_symbol'), 'Find document symbols' },
  }

  vim.api.nvim_create_autocmd({ 'LspAttach', 'LspDetach' }, {
    group = vim.api.nvim_create_augroup('ConfigLsp', {}),
    callback = function(ev)
      local client = vim.lsp.get_client_by_id(ev.data.client_id)
      if not client or client.name == 'mini.snippets' then return end
      -- Servers can register new capabilities after `LspAttach`.
      -- Keep all mappings until the last server detaches.
      if #servers(ev.buf, client.id) > 0 then return end
      for key, mapping in pairs(mappings) do
        local lhs = '<Leader>l' .. key
        if ev.event == 'LspAttach' then
          vim.keymap.set('n', lhs, mapping[1], { buf = ev.buf, desc = mapping[2] })
        else
          pcall(vim.keymap.del, 'n', lhs, { buf = ev.buf })
        end
      end
    end,
    desc = 'Keep LSP mappings while a language server is attached',
  })

  vim.pack.add({ 'https://github.com/neovim/nvim-lspconfig' })
  -- Limit automatic completion to common Lua trigger characters.
  local function lua_completion(client)
    local provider = client.server_capabilities.completionProvider
    if provider then provider.triggerCharacters = { '.', ':', '#', '(' } end
  end
  vim.lsp.config('emmylua_ls', { on_attach = lua_completion })
  vim.lsp.config('lua_ls', { on_attach = lua_completion })

  vim.lsp.enable({
    'clangd',
    'csharp_ls',
    'emmylua_ls',
    'fsautocomplete',
    'golangci_lint_ls',
    'gopls',
    'hls',
    'jdtls',
    'kotlin_lsp',
    'ocamllsp',
    'oxfmt',
    'oxlint',
    'rust_analyzer',
    'tinymist',
    'tsc',
    'ty',
    'zls',
  })
end)

-- Editing plugins -------------------------------------------------------------

safely('later', function() require('mini.extra').setup() end)

safely('later', function()
  -- Reserve `an`, `in`, `al` and `il` for Neovim's built-in text objects.
  require('mini.ai').setup({
    mappings = {
      around_next = 'aN',
      inside_next = 'iN',
      around_last = 'aL',
      inside_last = 'iL',
    },
  })
end)

safely('later', function() require('mini.align').setup() end)
safely('later', function() require('mini.bracketed').setup() end)

safely('later', function()
  local bufremove = require('mini.bufremove')
  local function delete()
    if vim.bo.modified then
      local choice = vim.fn.confirm(('Save changes to ' .. vim.fn.bufname() .. '?'), '&Yes\n&No\n&Cancel')
      if choice == 1 then
        vim.cmd.write()
        return bufremove.delete(0)
      elseif choice == 2 then
        return bufremove.delete(0, true)
      end
    else
      return bufremove.delete(0)
    end
  end

  vim.keymap.set('n', '<Leader>bd', delete, { desc = 'Delete buffer' })
  vim.keymap.set('n', '<Leader>bD', function() bufremove.delete(0, true) end, { desc = 'Delete buffer without saving' })

  vim.keymap.set('n', '<Leader>bw', bufremove.wipeout, { desc = 'Wipe out buffer' })
  vim.keymap.set(
    'n',
    '<Leader>bW',
    function() bufremove.wipeout(0, true) end,
    { desc = 'Wipe out buffer without saving' }
  )
end)

safely('later', function()
  local clue = require('mini.clue')
  clue.setup({
    window = { config = { width = 'auto' } },
    triggers = {
      { mode = { 'n', 'x' }, keys = '<Leader>' },
      { mode = { 'n', 'x' }, keys = '<LocalLeader>' },
      { mode = 'i', keys = '<C-X>' },
      { mode = { 'n', 'x' }, keys = 'g' },
      { mode = { 'n', 'x' }, keys = "'" },
      { mode = { 'n', 'x' }, keys = '`' },
      { mode = { 'n', 'x' }, keys = '"' },
      { mode = { 'c', 'i' }, keys = '<C-R>' },
      { mode = 'n', keys = '<C-W>' },
      { mode = { 'n', 'x' }, keys = 'b' },
      { mode = { 'n', 'x' }, keys = 'c' },
      { mode = { 'n', 'x' }, keys = 'z' },
      { mode = 'n', keys = '\\' },
      { mode = { 'n', 'x' }, keys = '[' },
      { mode = { 'n', 'x' }, keys = ']' },
    },
    clues = {
      clue.gen_clues.builtin_completion(),
      clue.gen_clues.g(),
      clue.gen_clues.marks(),
      clue.gen_clues.registers(),
      clue.gen_clues.square_brackets(),
      clue.gen_clues.windows(),
      clue.gen_clues.z(),

      { mode = 'n', keys = '<Leader>b', desc = '+Buffer' },
      { mode = 'n', keys = '<Leader>c', desc = '+Code' },
      { mode = 'n', keys = '<Leader>f', desc = '+File' },
      { mode = 'n', keys = '<Leader>g', desc = '+Git' },
      { mode = 'n', keys = '<Leader>l', desc = '+LSP' },
      { mode = 'n', keys = '<Leader>p', desc = '+Project' },
      { mode = 'n', keys = '<Leader>s', desc = '+Search' },
      { mode = 'n', keys = '<Leader>t', desc = '+Tab' },
      { mode = 'n', keys = '<Leader>u', desc = '+Utilities' },
      { mode = 'n', keys = '<Leader>v', desc = '+View' },

      { mode = 'x', keys = '<Leader>g', desc = '+Git' },
      { mode = 'x', keys = '<Leader>s', desc = '+Search' },
    },
  })
end)

safely('later', function() require('mini.cmdline').setup() end)
safely('later', function() require('mini.diff').setup() end)

safely('later', function()
  local git = require('mini.git')
  git.setup()
  vim.keymap.set('n', '<Leader>gs', git.show_at_cursor, { desc = 'Show Git info at cursor' })
  vim.keymap.set('x', '<Leader>gs', git.show_at_cursor, { desc = 'Show Git info for selection' })
  vim.keymap.set('n', '<Leader>gd', git.show_diff_source, { desc = 'Show source of Git diff' })
  vim.keymap.set('n', '<Leader>gr', git.show_range_history, { desc = 'Show Git history for range' })
end)

safely('later', function()
  local hipatterns = require('mini.hipatterns')
  local extra = require('mini.extra')
  local hi_words = extra.gen_highlighter.words

  hipatterns.setup({
    highlighters = {
      fixme = hi_words({ 'FIXME' }, 'MiniHipatternsFixme'),
      hack = hi_words({ 'HACK', 'XXX' }, 'MiniHipatternsHack'),
      todo = hi_words({ 'TODO' }, 'MiniHipatternsTodo'),
      note = hi_words({ 'NOTE' }, 'MiniHipatternsNote'),

      hex_color = hipatterns.gen_highlighter.hex_color(),
    },
  })

  vim.keymap.set('n', '<Leader>sH', extra.pickers.hipatterns, { desc = 'Find highlighted patterns' })
end)

safely('later', function() require('mini.input').setup() end)
safely('later', function() require('mini.jump').setup() end)
safely('later', function() require('mini.jump2d').setup() end)
safely('later', function() require('mini.move').setup() end)

-- Let `<CR>` accept completion before falling back to `mini.pairs`.
safely('later', function()
  local keymap = require('mini.keymap')

  keymap.setup()
  keymap.map_multistep('i', '<Tab>', { 'pmenu_next' })
  keymap.map_multistep('i', '<S-Tab>', { 'pmenu_prev' })
  keymap.map_multistep('i', '<CR>', { 'pmenu_accept', 'minipairs_cr' })
end)

safely('later', function() require('mini.pairs').setup({ modes = { command = true } }) end)

safely('later', function() require('mini.splitjoin').setup() end)

safely('later', function()
  require('mini.surround').setup({
    mappings = {
      add = 'ys',
      delete = 'ds',
      find = 'gN',
      find_left = 'gn',
      highlight = 'gm',
      replace = 'cs',
    },
  })

  -- Use `S` for a visual selection and `yss` for the current line.
  vim.keymap.del('x', 'ys')
  vim.keymap.set('x', 'S', [[:<C-u>lua MiniSurround.add('visual')<CR>]], { silent = true, desc = 'Surround selection' })
  vim.keymap.set('n', 'yss', 'ys_', { remap = true, desc = 'Surround current line' })
end)

-- Pickers ---------------------------------------------------------------------

safely('later', function()
  local pick = require('mini.pick')
  pick.setup({
    mappings = {
      caret_right = '<C-F>',
      caret_left = '<C-B>',

      scroll_down = '<C-J>',
      scroll_up = '<C-K>',
    },
  })

  local builtin = pick.builtin

  vim.keymap.set('n', { '<C-X>b', '<Leader>bb', '<LocalLeader>bb' }, builtin.buffers, { desc = 'Switch buffer' })

  vim.keymap.set(
    'n',
    '<C-X><C-F>',
    function() builtin.files(nil, { source = { cwd = vim.fn.expand('%:p:h') } }) end,
    { desc = "Find file in current file's directory" }
  )
  vim.keymap.set('n', '<Leader>sf', builtin.files, { desc = 'Find file in working directory' })

  vim.keymap.set('n', '<Leader>sg', builtin.grep_live, { desc = 'Search files as you type' })
  vim.keymap.set('n', '<Leader>sG', builtin.grep, { desc = 'Search files for a pattern' })
  vim.keymap.set(
    'n',
    '<Leader>sc',
    function() builtin.grep({ pattern = vim.fn.expand('<cword>') }) end,
    { desc = 'Search files for word under cursor' }
  )

  vim.keymap.set('n', '<Leader>up', builtin.resume, { desc = 'Resume picker' })

  vim.keymap.set('n', '<Leader>vh', builtin.help, { desc = 'Search help tags' })
end)

safely('later', function()
  local pickers = require('mini.extra').pickers

  vim.keymap.set(
    'n',
    '<Leader>ss',
    function() pickers.buf_lines({ scope = 'current' }) end,
    { desc = 'Search current buffer' }
  )
  vim.keymap.set('n', { '<Leader>bl', '<Leader>sb' }, pickers.buf_lines, { desc = 'Search all buffers' })
  vim.keymap.set('n', '<Leader>sh', pickers.history, { desc = 'Browse all history' })
  vim.keymap.set('n', '<Leader>s/', function() pickers.history({ scope = '/' }) end, { desc = 'Browse search history' })
  vim.keymap.set(
    'n',
    '<Leader>s:',
    function() pickers.history({ scope = ':' }) end,
    { desc = 'Browse command history' }
  )

  vim.keymap.set('n', '<Leader>gb', pickers.git_branches, { desc = 'Browse Git branches' })
  vim.keymap.set('n', '<Leader>gc', pickers.git_commits, { desc = 'Browse Git commits' })
  vim.keymap.set('n', '<Leader>gf', pickers.git_files, { desc = 'Find Git files' })
  vim.keymap.set('n', '<Leader>gh', pickers.git_hunks, { desc = 'Browse Git hunks' })

  vim.keymap.set('n', '<Leader>fr', pickers.oldfiles, { desc = 'Find recent file' })
  vim.keymap.set('n', '<Leader>fp', pickers.explorer, { desc = 'Browse files and directories' })

  vim.keymap.set('n', '<Leader>vc', pickers.colorschemes, { desc = 'Choose color scheme' })
  vim.keymap.set(
    'n',
    '<Leader>vd',
    function() pickers.diagnostic({ scope = 'current' }) end,
    { desc = 'Show diagnostics in current buffer' }
  )
  vim.keymap.set('n', '<Leader>vD', pickers.diagnostic, { desc = 'Show diagnostics in all buffers' })
  vim.keymap.set('n', '<Leader>vr', pickers.registers, { desc = 'Browse registers' })
  vim.keymap.set('n', '<Leader>vt', pickers.treesitter, { desc = 'Browse Tree-sitter nodes' })
  vim.keymap.set('n', '<Leader>vk', pickers.keymaps, { desc = 'Browse keymaps' })
  vim.keymap.set('n', '<Leader>vo', pickers.options, { desc = 'Browse options' })
  vim.keymap.set('n', '<Leader>vm', pickers.marks, { desc = 'Browse marks' })
  vim.keymap.set(
    'n',
    '<Leader>vq',
    function() pickers.list({ scope = 'quickfix' }) end,
    { desc = 'Browse quickfix list' }
  )
  vim.keymap.set('n', '<Leader>v:', pickers.commands, { desc = 'Browse commands' })
  vim.keymap.set('n', '<Leader>vH', pickers.hl_groups, { desc = 'Browse highlight groups' })
end)

-- Snippets --------------------------------------------------------------------

safely('later', function()
  local snippets = require('mini.snippets')
  -- `mini.snippets` uses the Tree-sitter language when available and falls back to the filetype.
  local patterns = {
    cs = { 'csharp.json' },
    c_sharp = { 'csharp.json' },
    sh = { 'shell.json' },
    bash = { 'shell.json', 'bash.json' },
    zsh = { 'shell.json' },
    markdown_inline = { 'markdown.json' },
    dart = { 'dart.json', 'dart/flutter.json' },
    javascript = { 'javascript.json', 'ecma/doc.json' },
    typescript = { 'javascript.json', 'typescript.json', 'ecma/doc.json' },
    jsx = { 'javascript.json', 'ecma/*.json' },
    tsx = { 'javascript.json', 'typescript.json', 'ecma/*.json' },
  }
  patterns.javascriptreact = patterns.jsx
  patterns.typescriptreact = patterns.tsx
  local from_lang = snippets.gen_loader.from_lang({ lang_patterns = patterns })

  snippets.setup({
    snippets = {
      snippets.gen_loader.from_file(vim.fs.joinpath(vim.fn.stdpath('config'), 'snippets', 'global.json')),
      function(context)
        local buf = context.buf_id or 0
        local ft = vim.bo[buf].filetype
        -- The Bash parser also handles POSIX shell scripts, so check `b:is_bash`.
        if ft == 'sh' and (context.lang == 'sh' or context.lang == 'bash') then
          local lang = vim.b[buf].is_bash == 1 and 'bash' or 'sh'
          context = vim.tbl_extend('force', context, { lang = lang })
        end
        -- The JavaScript parser also handles JSX.
        if context.lang == 'javascript' and ft == 'javascriptreact' then
          context = vim.tbl_extend('force', context, { lang = 'jsx' })
        end
        return from_lang(context)
      end,
    },
  })
  snippets.start_lsp_server()
end)

-- Formatting ------------------------------------------------------------------

safely('later', function()
  local trailspace = require('mini.trailspace')
  trailspace.setup()
  vim.api.nvim_create_user_command('Trim', function()
    trailspace.trim()
    trailspace.trim_last_lines()
  end, { desc = 'Remove trailing whitespace and final blank lines' })
end)

safely('later', function()
  vim.pack.add({ 'https://github.com/stevearc/conform.nvim' })

  local conform = require('conform')
  conform.setup({
    formatters = {
      ['google-java-format'] = {
        append_args = { '--aosp' },
      },
    },
    -- A fallback that trims whitespace would change the contents of shell heredocs.
    ---@type table<string, conform.FiletypeFormatter>
    formatters_by_ft = {
      c = { 'clang-format' },
      cpp = { 'clang-format' },
      cs = { 'csharpier' },
      css = { 'oxfmt' },
      dockerfile = { 'dockerfmt' },
      fsharp = { 'fantomas' },
      go = { 'gofmt', 'golangci-lint' },
      haskell = { 'ormolu' },
      html = { 'oxfmt' },
      java = { 'google-java-format' },
      javascript = { 'oxlint', 'oxfmt' },
      javascriptreact = { 'oxlint', 'oxfmt' },
      json = { 'oxfmt' },
      jsonc = { 'oxfmt' },
      kotlin = { 'ktlint' },
      lua = { 'stylua' },
      markdown = { 'oxfmt' },
      nix = { 'nixfmt' },
      ocaml = { 'ocamlformat' },
      python = { 'ruff_fix', 'ruff_format' },
      rust = { 'rustfmt' },
      sql = { 'sqruff' },
      toml = { 'oxfmt' },
      typescript = { 'oxlint', 'oxfmt' },
      typescriptreact = { 'oxlint', 'oxfmt' },
      typst = { 'typstyle' },
      yaml = { 'oxfmt' },
      vue = { 'oxlint', 'oxfmt' },
      zig = { 'zigfmt' },
    },
  })
  vim.keymap.set('n', '<Leader>cf', function() conform.format({ async = true }) end, { desc = 'Format buffer' })
  vim.keymap.set('n', '<Leader>cF', vim.cmd.ConformInfo, { desc = 'Show formatter info' })
end)

-- Workspaces, search and Git --------------------------------------------------

safely('later', function()
  vim.pack.add({ 'https://github.com/natecraddock/workspaces.nvim' })

  local workspaces = require('workspaces')
  workspaces.setup({
    cd_type = 'tab',
    hooks = {
      open = function() require('mini.pick').builtin.files() end,
    },
  })

  vim.keymap.set('n', '<Leader>pp', workspaces.open, { desc = 'Open workspace' })
  vim.keymap.set('n', '<Leader>pa', workspaces.add, { desc = 'Add workspace' })
  vim.keymap.set('n', '<Leader>pr', workspaces.remove, { desc = 'Remove workspace' })
  vim.keymap.set('n', '<Leader>pl', workspaces.list_dirs, { desc = 'List workspace directories' })
  vim.keymap.set('n', '<Leader>ps', workspaces.sync_dirs, { desc = 'Sync workspace directories' })
end)

safely('later', function()
  vim.pack.add({ 'https://github.com/MagicDuck/grug-far.nvim' })
  local grug_far = require('grug-far')
  vim.keymap.set('n', '<Leader>sr', grug_far.open, { desc = 'Search and replace' })
  vim.keymap.set('x', '<Leader>sr', grug_far.with_visual_selection, { desc = 'Search and replace using selection' })
end)

safely('later', function()
  vim.pack.add({
    'https://github.com/NeogitOrg/neogit',
    -- Neogit uses `codediff.nvim` for side-by-side diffs.
    'https://github.com/esmuellert/codediff.nvim',
  })

  local neogit = require('neogit')
  neogit.setup({})
  vim.keymap.set('n', '<Leader>gn', neogit.open, { desc = 'Show Git status for working directory' })

  vim.keymap.set(
    'n',
    '<Leader>gg',
    function() neogit.open({ cwd = '%:p:h' }) end,
    { desc = "Show Git status for current file's directory" }
  )
end)

-- Comments and colorschemes ---------------------------------------------------

safely('later', function()
  vim.pack.add({ 'https://github.com/folke/ts-comments.nvim' })
  require('ts-comments').setup()
end)

safely(
  'later',
  function()
    vim.pack.add({
      { src = 'https://github.com/catppuccin/nvim', name = 'catppuccin' },
      'https://github.com/craftzdog/solarized-osaka.nvim',
      'https://github.com/dalugm/jinlor.nvim',
      'https://github.com/ellisonleao/gruvbox.nvim',
      'https://github.com/folke/tokyonight.nvim',
      'https://github.com/olimorris/onedarkpro.nvim',
      'https://github.com/projekt0n/github-nvim-theme',
      'https://github.com/rebelot/kanagawa.nvim',
    })
  end
)
