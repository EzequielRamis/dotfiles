vim.keymap.set("n", " ", "<Nop>", { silent = true, remap = false })
vim.g.mapleader = " "

vim.keymap.set("n", "<leader><leader>", function()
  require("fff").find_files()
end, { desc = "Find files in project" })
