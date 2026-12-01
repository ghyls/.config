-- Leader must be set before plugins load.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- nvim-tree replaces netrw.
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Clipboard over OSC 52 (works through ssh/tmux); <leader>y yanks to it.
vim.g.clipboard = 'osc52'

-- [[ Options ]]
local o = vim.opt
o.number = true
o.relativenumber = true
o.mouse = 'a'
o.showmode = false -- shown in the statusline
o.textwidth = 80
o.breakindent = true
o.undofile = true
o.ignorecase = true
o.smartcase = true
o.signcolumn = 'yes'
o.updatetime = 250
o.timeoutlen = 300
o.splitright = true
o.splitbelow = true
o.list = true
o.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
o.inccommand = 'split'
o.cursorline = true
o.scrolloff = 10
o.expandtab = true
o.softtabstop = 4
o.shiftwidth = 4

-- [[ Keymaps ]]
local map = vim.keymap.set
map('n', '<Esc>', '<cmd>nohlsearch<CR>')
map('i', 'jk', '<Esc>')
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })
map({ 'n', 'v' }, '<leader>y', '"+y', { desc = 'Yank to system clipboard' })
map('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })

map('n', '<leader>ts', function()
  vim.wo.spell = not vim.wo.spell
  vim.notify('Spell check ' .. (vim.wo.spell and 'on' or 'off'))
end, { desc = '[T]oggle [S]pell check' })

-- Toggle hard-wrapping at 'textwidth' while typing ('formatoptions' "t"), buffer-local.
map('n', '<leader>tw', function()
  local on = vim.bo.formatoptions:find 't' ~= nil
  if on then
    vim.opt_local.formatoptions:remove 't'
  else
    vim.opt_local.formatoptions:append 't'
  end
  vim.notify('Auto-wrap ' .. (on and 'off' or 'on'))
end, { desc = '[T]oggle auto-[W]rap' })

vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking text',
  group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

require('user.treesitter_compat').apply()
require 'user.git_diff'

-- [[ Plugins (lazy.nvim) ]] — specs live in lua/plugins/*.lua
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', 'https://github.com/folke/lazy.nvim.git', lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

-- On EOS (FUSE), git clones are ~10x slower: fewer parallel clones, longer timeout.
local on_eos = vim.fn.stdpath('data'):find '^/eos/' ~= nil
require('lazy').setup('plugins', {
  concurrency = on_eos and 4 or nil,
  git = { timeout = on_eos and 900 or 120 },
})
