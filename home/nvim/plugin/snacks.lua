vim.pack.add({
  { src = "https://github.com/folke/snacks.nvim" },
})

require("snacks").setup({
  image = { enabled = true },
  bigfile = { enabled = true },
  indent = { enabled = true },
})

