{
  config,
  lib,
  pkgs,
  ...
}:

{
  xdg.configFile."nvim/init.lua".source =
    config.lib.file.mkOutOfStoreSymlink "/home/ezequiel/.dotfiles/home/nvim/init.lua";
}
