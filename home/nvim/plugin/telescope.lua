vim.pack.add({
  'https://github.com/nvim-lua/plenary.nvim',  -- required dependency
  { src = 'https://github.com/nvim-telescope/telescope.nvim', version = '0.1.x' },
})

require('telescope').setup({
    defaults = {
        preview = {
            treesitter = false
        }
    }
})

