-- :GitDiff [args]  — unified (GitHub-style) git diff in a scratch buffer.
--   :GitDiff                    working tree vs HEAD~1
--   :GitDiff HEAD~3             working tree vs any ref
--   :GitDiff --word-diff HEAD~1 word-level diff (good for LaTeX)
--   :GitDiff HEAD~1 -- %        current file only
-- Inside the diff buffer: q closes it.

vim.api.nvim_create_user_command('GitDiff', function(opts)
  local args = opts.args ~= '' and opts.args or 'HEAD~1'
  args = args:gsub('%%', vim.fn.shellescape(vim.fn.expand '%'))
  local root = vim.fn.systemlist('git -C ' .. vim.fn.shellescape(vim.fn.expand '%:p:h') .. ' rev-parse --show-toplevel')[1]
  if vim.v.shell_error ~= 0 then
    vim.notify('GitDiff: not in a git repository', vim.log.levels.ERROR)
    return
  end
  local out = vim.fn.systemlist('git -C ' .. vim.fn.shellescape(root) .. ' diff --no-color ' .. args)
  if #out == 0 then
    vim.notify('GitDiff: no differences', vim.log.levels.INFO)
    return
  end
  vim.cmd 'tabnew'
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, out)
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = 'diff'
  vim.api.nvim_buf_set_name(buf, 'git diff ' .. args)
  vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true })
end, { nargs = '*', complete = 'file', desc = 'Unified git diff in a scratch tab' })

-- :GitReview [ref]  — toggle an editable, inline (GitHub-style) diff in the real buffers,
-- via gitsigns: old lines shown as virtual lines above, changed words highlighted.
--   :GitReview          compare against the current gitsigns base (set with :Gitsigns change_base)
--   :GitReview HEAD~3   switch the gitsigns base to a ref, then show the diff
--   :GitReview          (again) back to normal; a base set by :GitReview <ref> is restored
-- ]c / [c jump between changes; <leader>hr resets a hunk to the base version.
local review_on = false
local patch_virt_wrap -- defined below
local prev_base = nil -- base to restore on exit, only when GitReview <ref> changed it
local restore_base = false

local function current_base()
  local c = require('gitsigns.cache').cache[vim.api.nvim_get_current_buf()]
  return c and c.git_obj and c.git_obj.revision or nil -- nil = index (gitsigns default)
end

vim.api.nvim_create_user_command('GitReview', function(opts)
  local gs = require 'gitsigns'
  patch_virt_wrap()
  if review_on and opts.args == '' then
    if restore_base then
      gs.change_base(prev_base, true)
    end
    gs.toggle_deleted(false)
    gs.toggle_word_diff(false)
    gs.toggle_linehl(false)
    review_on, restore_base, prev_base = false, false, nil
    vim.notify 'GitReview off'
    return
  end
  if opts.args ~= '' then
    if not restore_base then
      prev_base, restore_base = current_base(), true
    end
    gs.change_base(opts.args, true)
  end
  gs.toggle_deleted(true)
  gs.toggle_word_diff(true)
  gs.toggle_linehl(true)
  review_on = true
  vim.notify('GitReview vs ' .. (opts.args ~= '' and opts.args or current_base() or 'index'))
end, { nargs = '?', desc = 'Toggle inline editable diff vs the gitsigns base' })
vim.keymap.set('n', '<leader>gr', '<cmd>GitReview<cr>', { desc = '[G]it [R]eview toggle (inline diff vs gitsigns base)' })

-- Wrap gitsigns' deleted (virtual) lines to the window width.
-- Neovim never wraps virt_lines, so long removed lines (one-line LaTeX paragraphs)
-- get cut off at the window edge. We split them into window-width rows before
-- gitsigns places them, breaking at spaces when 'linebreak' is set. Only applies
-- in windows with 'wrap' on. Patches gitsigns internals (render.virt + deleted_preview).
patch_virt_wrap = function()
  local ok_v, Virt = pcall(require, 'gitsigns.render.virt')
  local ok_d, DP = pcall(require, 'gitsigns.deleted_preview')
  if ok_v and ok_d and not Virt._wrap_patched then
    Virt._wrap_patched = true
    local api, fn = vim.api, vim.fn
    local cur_win = nil -- window being drawn (set around deleted_preview.on_win)

    local orig_on_win = DP.on_win
    DP.on_win = function(winid, ...)
      cur_win = winid
      local ok, res = pcall(orig_on_win, winid, ...)
      cur_win = nil
      if not ok then
        error(res)
      end
      return res
    end

    local function chunks_width(chunks)
      local w = 0
      for _, c in ipairs(chunks) do
        w = w + fn.strdisplaywidth(c[1])
      end
      return w
    end

    -- Split body chunks into rows of at most `avail` display columns.
    local function wrap_body(body, avail, linebreak)
      -- flatten to cells {ch, hl, w}, dropping the trailing pad gitsigns adds
      local cells = {}
      for _, c in ipairs(body) do
        local n = fn.strchars(c[1])
        for i = 0, n - 1 do
          local ch = fn.strcharpart(c[1], i, 1)
          cells[#cells + 1] = { ch, c[2], fn.strdisplaywidth(ch) }
        end
      end
      local pad_hl = #body > 0 and body[#body][2] or 'Normal'
      while #cells > 0 and cells[#cells][1] == ' ' do
        cells[#cells] = nil
      end

      local rows, start = {}, 1
      while start <= #cells do
        local w, stop, last_space = 0, start - 1, nil
        while stop + 1 <= #cells and w + cells[stop + 1][3] <= avail do
          stop = stop + 1
          w = w + cells[stop][3]
          if cells[stop][1] == ' ' then
            last_space = stop
          end
        end
        if stop < start then
          stop = start
        end -- a single over-wide char
        if linebreak and stop < #cells and last_space and last_space > start then
          stop = last_space
        end
        local row, rw = {}, 0
        for i = start, stop do
          local c = cells[i]
          local prev = row[#row]
          if prev and prev[2] == c[2] then
            prev[1] = prev[1] .. c[1]
          else
            row[#row + 1] = { c[1], c[2] }
          end
          rw = rw + c[3]
        end
        if rw < avail then
          row[#row + 1] = { string.rep(' ', avail - rw), pad_hl }
        end
        rows[#rows + 1] = row
        start = stop + 1
      end
      if #rows == 0 then
        rows[1] = { { string.rep(' ', avail), pad_hl } }
      end
      return rows
    end

    local orig_render = Virt.render
    Virt.render = function(lines, opts)
      opts = opts or {}
      local win = (cur_win and api.nvim_win_is_valid(cur_win)) and cur_win or api.nvim_get_current_win()
      if not vim.wo[win].wrap then
        return orig_render(lines, opts)
      end
      local info = fn.getwininfo(win)[1]
      local avail = api.nvim_win_get_width(win) - (info and info.textoff or 0)
      if avail < 10 then
        return orig_render(lines, opts)
      end

      local bodies = orig_render(lines, vim.tbl_extend('force', opts, { prefix = false }))
      local out = {}
      for i, line in ipairs(lines) do
        local prefix = {}
        if type(opts.prefix) == 'function' then
          prefix = opts.prefix(i, line) or {}
        elseif type(opts.prefix) == 'table' then
          prefix = opts.prefix[i] or {}
        end
        local pw = chunks_width(prefix)
        local cont = pw > 0 and { { string.rep(' ', pw), prefix[#prefix][2] } } or {}
        for r, row in ipairs(wrap_body(bodies[i], avail, vim.wo[win].linebreak)) do
          local vline = vim.deepcopy(r == 1 and prefix or cont)
          vim.list_extend(vline, row)
          out[#out + 1] = vline
        end
      end
      return out
    end
  end
end
