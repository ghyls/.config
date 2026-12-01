-- nvim-treesitter `main` branch: it only installs parsers; highlighting and
-- indent are Neovim's own, started per buffer by the FileType autocmd below.
return {
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  build = ':TSUpdate',
  lazy = false, -- `main` does not support lazy-loading
  config = function()
    local ts = require 'nvim-treesitter'
    ts.setup()
    ts.install { 'bash', 'c', 'diff', 'html', 'latex', 'lua', 'luadoc', 'markdown', 'markdown_inline', 'query', 'vim', 'vimdoc' }

    local regex_highlight = { ruby = true } -- languages that also need vim syntax for indent
    -- markdown: treesitter's indentexpr breaks gq/gw's hanging indent on wrapped list items.
    local no_indent = { ruby = true, markdown = true }

    local function start(buf, lang)
      -- A missing or ABI-incompatible parser makes start() throw; don't abort loading.
      if not vim.api.nvim_buf_is_valid(buf) or not pcall(vim.treesitter.start, buf, lang) then
        return
      end
      if regex_highlight[lang] then
        vim.bo[buf].syntax = 'on'
      end
      if not no_indent[lang] then
        vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end

    local function set(list)
      local s = {}
      for _, v in ipairs(list) do
        s[v] = true
      end
      return s
    end
    -- Both scan the filesystem, so build them once and update by hand.
    local installed, available

    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('treesitter-start', { clear = true }),
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
        if not lang then
          return
        end
        installed = installed or set(ts.get_installed 'parsers')
        if installed[lang] then
          return start(args.buf, lang)
        end
        -- Auto-install supported-but-missing parsers, then start once they land.
        available = available or set(ts.get_available())
        if not available[lang] then
          return
        end
        ts.install(lang):await(function(err)
          if not err then
            installed[lang] = true
            vim.schedule(function()
              start(args.buf, lang)
            end)
          end
        end)
      end,
    })
  end,
}
