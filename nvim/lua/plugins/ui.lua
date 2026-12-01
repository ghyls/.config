return {
  {
    'rebelot/kanagawa.nvim',
    priority = 1000, -- load before other start plugins
    config = function()
      require('kanagawa').setup { colors = { palette = { sumiInk3 = '#16161c' } } }
      vim.cmd.colorscheme 'kanagawa'
    end,
  },

  { -- Shows pending keybinds
    'folke/which-key.nvim',
    event = 'VimEnter',
    opts = {
      delay = 0,
      spec = {
        { '<leader>c', group = '[C]ode', mode = { 'n', 'x' } },
        { '<leader>d', group = '[D]ocument' },
        { '<leader>r', group = '[R]ename' },
        { '<leader>s', group = '[S]earch' },
        { '<leader>w', group = '[W]orkspace' },
        { '<leader>t', group = '[T]oggle' },
        { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
        { '<leader>g', group = '[G]it review' },
      },
    },
  },

  {
    'echasnovski/mini.nvim',
    config = function()
      require('mini.ai').setup { n_lines = 500 } -- va), yinq, ci'
      require('mini.surround').setup() -- saiw), sd', sr)'
      local statusline = require 'mini.statusline'
      statusline.setup()
      ---@diagnostic disable-next-line: duplicate-set-field
      statusline.section_location = function()
        return '%2l:%-2v'
      end
    end,
  },

  { 'folke/todo-comments.nvim', event = 'VimEnter', dependencies = 'nvim-lua/plenary.nvim', opts = { signs = false } },

  { 'lukas-reineke/indent-blankline.nvim', main = 'ibl', opts = {} },

  {
    'MeanderingProgrammer/render-markdown.nvim',
    ft = 'markdown',
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'echasnovski/mini.nvim' },
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
      code = {
        width = 'block', -- highlight only the code, not the full window width
        -- Keep fence lines visible so the buffer lines up with insert mode.
        border = 'none',
        conceal_delimiters = false,
      },
    },
    config = function(_, opts)
      require('render-markdown').setup(opts)
      -- RenderMarkdownH4Bg links to DiffDelete, which in kanagawa also sets a red
      -- foreground; give it a bg-only color so H4 text matches the other levels.
      local function fix_h4()
        vim.api.nvim_set_hl(0, 'RenderMarkdownH4Bg', { bg = '#48415A', fg = 'NONE' })
      end
      fix_h4()
      vim.api.nvim_create_autocmd('ColorScheme', {
        group = vim.api.nvim_create_augroup('RenderMarkdownH4Fix', { clear = true }),
        callback = fix_h4,
      })
    end,
  },
}
