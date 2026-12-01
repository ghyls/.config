return {
  {
    'lervag/vimtex',
    lazy = false, -- VimTeX must not be lazy-loaded
    init = function()
      vim.g.vimtex_view_method = 'skim'
      -- Focus Skim after :VimtexView and forward-search to the current line.
      vim.g.vimtex_view_skim_activate = 1
      vim.g.vimtex_view_skim_sync = 1
    end,
  },

  { 'Civitasv/cmake-tools.nvim', opts = {} },
}
