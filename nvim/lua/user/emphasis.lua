-- Toggle a prefix/suffix pair (e.g. "**"/"**" or "\textbf{"/"}") around the word
-- under the cursor or the Visual selection. Running it again on wrapped text
-- removes the markers instead of nesting them. Single-line only.
local M = {}

---@param srow integer 1-indexed row
---@param scol integer 1-indexed inclusive byte col
---@param ecol integer 1-indexed inclusive byte col
local function toggle_range(prefix, suffix, srow, scol, erow, ecol)
  if srow ~= erow then
    vim.notify('emphasis: multi-line selection not supported', vim.log.levels.WARN)
    return
  end
  local line = vim.api.nvim_buf_get_lines(0, srow - 1, srow, false)[1]
  local text = line:sub(scol, ecol)
  local new_line
  if line:sub(scol - #prefix, scol - 1) == prefix and line:sub(ecol + 1, ecol + #suffix) == suffix then
    new_line = line:sub(1, scol - #prefix - 1) .. text .. line:sub(ecol + #suffix + 1)
  else
    new_line = line:sub(1, scol - 1) .. prefix .. text .. suffix .. line:sub(ecol + 1)
  end
  vim.api.nvim_buf_set_lines(0, srow - 1, srow, false, { new_line })
end

---Normal mode: select the word like "viw" (sets '< and '>), then toggle.
function M.toggle_word(prefix, suffix)
  vim.cmd 'normal! viw\27'
  local s, e = vim.fn.getpos "'<", vim.fn.getpos "'>"
  toggle_range(prefix, suffix, s[2], s[3], e[2], e[3])
end

---Visual mode: must run while still in Visual mode (a Lua-function RHS does
---not set '< / '> first), so read the live "v" and "." positions instead.
function M.toggle_visual(prefix, suffix)
  local v, c = vim.fn.getpos 'v', vim.fn.getpos '.'
  local srow, scol, erow, ecol = v[2], v[3], c[2], c[3]
  if erow < srow or (erow == srow and ecol < scol) then
    srow, scol, erow, ecol = erow, ecol, srow, scol
  end
  vim.cmd 'normal! \27' -- leave Visual mode before editing
  toggle_range(prefix, suffix, srow, scol, erow, ecol)
end

---Buffer-local <leader>b / <leader>i (normal and visual) for bold and italic.
function M.map(bold, italic)
  for key, pair in pairs { ['<leader>b'] = { bold, 'bold' }, ['<leader>i'] = { italic, 'italic' } } do
    local p, s, name = pair[1][1], pair[1][2], pair[2]
    vim.keymap.set('n', key, function()
      M.toggle_word(p, s)
    end, { buffer = true, desc = 'Toggle ' .. name .. ' (word)' })
    vim.keymap.set('x', key, function()
      M.toggle_visual(p, s)
    end, { buffer = true, desc = 'Toggle ' .. name .. ' (selection)' })
  end
end

return M
