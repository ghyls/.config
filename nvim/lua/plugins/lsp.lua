return {
  { -- Installs LSP servers and tools; mason puts them on PATH
    'williamboman/mason.nvim',
    dependencies = 'WhoIsSethDaniel/mason-tool-installer.nvim',
    config = function()
      require('mason').setup()
      require('mason-tool-installer').setup {
        ensure_installed = { 'clangd', 'lua-language-server', 'stylua', 'gersemi', 'cmakelint', 'beautysh', 'ruff' },
      }
    end,
  },

  {
    'neovim/nvim-lspconfig', -- server defaults, used by vim.lsp.enable()
    dependencies = { 'williamboman/mason.nvim', 'saghen/blink.cmp', { 'j-hui/fidget.nvim', opts = {} } },
    config = function()
      vim.lsp.config('clangd', {
        -- Pin the system clangd: after `cmsenv`, a bare "clangd" resolves to the
        -- CMSSW llvm external on cvmfs, built against a newer libstdc++ than the host.
        cmd = { '/usr/bin/clangd' },
        -- `cmsenv` also prepends CMSSW's libstdc++ to LD_LIBRARY_PATH, which crashes
        -- the system clangd with a symbol lookup error; clear it.
        cmd_env = { LD_LIBRARY_PATH = '' },
        root_markers = { '.clangd', '.clang-tidy', '.clang-format', 'compile_commands.json', 'compile_flags.txt', 'configure.ac', '.git' },
      })
      vim.lsp.config('lua_ls', {
        settings = { Lua = { completion = { callSnippet = 'Replace' } } },
      })
      -- ruff: Python lint diagnostics; stylua: Lua formatting via LSP.
      vim.lsp.enable { 'clangd', 'lua_ls', 'ruff', 'stylua' }

      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
        callback = function(event)
          local function map(keys, func, desc, mode)
            vim.keymap.set(mode or 'n', keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end
          local tb = require 'telescope.builtin'
          map('gd', tb.lsp_definitions, '[G]oto [D]efinition')
          map('gr', tb.lsp_references, '[G]oto [R]eferences')
          map('gI', tb.lsp_implementations, '[G]oto [I]mplementation')
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('<leader>D', tb.lsp_type_definitions, 'Type [D]efinition')
          map('<leader>ds', tb.lsp_document_symbols, '[D]ocument [S]ymbols')
          map('<leader>ws', tb.lsp_dynamic_workspace_symbols, '[W]orkspace [S]ymbols')
          map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
          map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if not client then
            return
          end
          local methods = vim.lsp.protocol.Methods

          -- Highlight references of the word under the cursor while it rests.
          if client:supports_method(methods.textDocument_documentHighlight, event.buf) then
            local group = vim.api.nvim_create_augroup('lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = group,
              callback = vim.lsp.buf.document_highlight,
            })
            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = group,
              callback = vim.lsp.buf.clear_references,
            })
            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          if client:supports_method(methods.textDocument_inlayHint, event.buf) then
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end
        end,
      })

      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        },
        virtual_text = { source = 'if_many', spacing = 2 },
      }
    end,
  },

  { -- Lua LSP support for the Neovim API and plugins
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = { library = { { path = '${3rd}/luv/library', words = { 'vim%.uv' } } } },
  },

  { -- Completion (sets LSP capabilities for all servers itself)
    'saghen/blink.cmp',
    version = '*', -- release tag, ships prebuilt binaries
    dependencies = 'rafamadriz/friendly-snippets',
    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      completion = {
        menu = {
          -- No auto-popup in markdown prose; trigger with <C-space> there.
          auto_show = function(ctx)
            return vim.bo[ctx.bufnr].filetype ~= 'markdown'
          end,
        },
      },
      appearance = { use_nvim_cmp_as_default = true },
    },
  },

  { -- Formatting
    'stevearc/conform.nvim',
    cmd = 'ConformInfo',
    keys = {
      {
        '<leader>mp',
        function()
          require('conform').format { lsp_format = 'fallback', timeout_ms = 5000 }
        end,
        mode = { 'n', 'v' },
        desc = '[F]ormat file or range',
      },
    },
    opts = {
      formatters_by_ft = {
        c = { 'clang-format' },
        cpp = { 'clang-format' },
        cmake = { 'gersemi' },
        markdown = { 'mdsf' },
        xml = { 'xmlformatter' },
        sh = { 'beautysh' },
        python = { 'ruff_format' },
      },
    },
  },
}
