local left, right = 'function() ', ' end'

-- The Lua parser finds the matching `end` even with nested blocks or strings containing `end`.
local function anonymous_function()
  local parser = vim.treesitter.get_parser()
  if not parser then return end
  parser:parse()
  local node = vim.treesitter.get_node()
  while node do
    local kind = node:type()
    if kind == 'function_definition' or kind == 'function_declaration' then
      local text = vim.treesitter.get_node_text(node, 0)
      if vim.startswith(text, left) and vim.endswith(text, right) and #text >= #left + #right then
        local row, col, last_row, last_col = node:range()
        return {
          left = { from = { line = row + 1, col = col + 1 }, to = { line = row + 1, col = col + #left } },
          right = {
            from = { line = last_row + 1, col = last_col - #right + 1 },
            to = { line = last_row + 1, col = last_col },
          },
        }
      end
    end
    node = node:parent()
  end
  -- Fall back to a pattern when `ysiwL` leaves the code temporarily incomplete.
  return { '%f[%w_]function%(%) ()[%w_]+() end%f[^%w_]' }
end

vim.b.minisurround_config = {
  custom_surroundings = {
    c = {
      input = { '%[%[().-()%]%]' },
      output = { left = '[[', right = ']]' },
    },
    L = {
      input = anonymous_function,
      output = { left = left, right = right },
    },
  },
}

vim.b.undo_ftplugin = (vim.b.undo_ftplugin or '') .. '\nunlet! b:minisurround_config'
