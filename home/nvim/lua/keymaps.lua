vim.keymap.set("n", " ", "<Nop>", { silent = true, remap = false })
vim.g.mapleader = " "

vim.keymap.set("n", "<leader><leader>", function()
  require("fff").find_files()
end, { desc = "Find files in project" })

vim.keymap.set("n", "<leader>sp", function()
  require("fff").live_grep()
end, { desc = "LiFFFe grep" })

vim.keymap.set("n", "<leader>ss", function()
  require("fff").live_grep_under_cursor()
end, { desc = "LiFFFe grep" })

vim.keymap.set("n", "<leader>fs", ":w<CR>")
vim.keymap.set("n", "<leader>o", ":Explore<CR>")

vim.keymap.set("n", "<leader>bn", ":bnext<CR>")
vim.keymap.set("n", "<leader>bp", ":bprev<CR>")
vim.keymap.set("n", "<leader>bb", "<cmd>Telescope buffers<CR>")
