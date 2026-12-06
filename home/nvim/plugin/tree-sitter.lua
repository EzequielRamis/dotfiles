vim.pack.add({
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter' },
})

require('nvim-treesitter').setup({
  install_dir = vim.fn.stdpath('data') .. '/site',
})

require('nvim-treesitter').install({
  'lua',
  'vim',
  'vimdoc',
  'bash',
  'json',
  'yaml',
  'python',
  'javascript',
  'typescript',
  'html',
  'css',
  'markdown',
  'markdown_inline',
  'haskell',
  'nix'
})

vim.api.nvim_create_autocmd('FileType', {
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})
