-- :GitDiff [args]  — unified (GitHub-style) git diff in a scratch buffer.
--   :GitDiff                    working tree vs HEAD~1
--   :GitDiff HEAD~3             working tree vs any ref
--   :GitDiff --word-diff HEAD~1 word-level diff (good for LaTeX)
--   :GitDiff HEAD~1 -- %        current file only
-- Inside the diff buffer: q closes it.

vim.api.nvim_create_user_command('GitDiff', function(opts)
  local args = opts.args ~= '' and opts.args or 'HEAD~1'
  args = args:gsub('%%', vim.fn.shellescape(vim.fn.expand('%')))
  local root = vim.fn.systemlist('git -C ' .. vim.fn.shellescape(vim.fn.expand('%:p:h')) .. ' rev-parse --show-toplevel')[1]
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
local prev_base = nil -- base to restore on exit, only when GitReview <ref> changed it
local restore_base = false

local function current_base()
  local c = require('gitsigns.cache').cache[vim.api.nvim_get_current_buf()]
  return c and c.git_obj and c.git_obj.revision or nil -- nil = index (gitsigns default)
end

vim.api.nvim_create_user_command('GitReview', function(opts)
  local gs = require 'gitsigns'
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
