{
  config,
  lib,
  pkgs,
  ...
}:

{
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "/home/ezequiel/.dotfiles/home/nvim";
  home.packages = with pkgs; [ tree-sitter haskell-language-server ];
}
