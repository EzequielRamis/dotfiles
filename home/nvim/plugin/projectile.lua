if vim.g.loaded_projectile then
  return
end
vim.g.loaded_projectile = 1

vim.api.nvim_create_user_command('ProjectileAdd', function(opts)
  require('projectile').add(opts.args)
end, { nargs = '?', complete = 'dir', desc = 'Add a project directory' })

vim.api.nvim_create_user_command('ProjectileRemove', function(opts)
  require('projectile').remove(opts.args)
end, { nargs = '?', complete = 'dir', desc = 'Remove a project directory' })

vim.api.nvim_create_user_command('ProjectileSwitch', function()
  require('projectile').switch()
end, { desc = 'Fuzzy search projects and open fff' })

vim.keymap.set('n', '<leader>pp', function() require('projectile').switch() end, { desc = 'Switch project (fff)' })
vim.keymap.set('n', '<leader>pa', function() require('projectile').add() end, { desc = 'Add current project' })
vim.keymap.set('n', '<leader>pr', function() require('projectile').remove() end, { desc = 'Remove a project' })
