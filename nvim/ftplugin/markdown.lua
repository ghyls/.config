-- gq skips code blocks; gw ignores 'formatexpr', so it gets its own operator.
vim.bo.formatexpr = "v:lua.require'user.markdown_format'.formatexpr()"
vim.keymap.set({ 'n', 'x' }, 'gw', function()
  return require('user.markdown_format').gw_keys()
end, { buffer = true, expr = true, desc = 'Format text (preserving code blocks)' })

vim.wo.spell = true -- toggle with <leader>ts
vim.bo.spelllang = 'en_us'

require('user.emphasis').map({ '**', '**' }, { '*', '*' })
