{
  config,
  lib,
  pkgs,
  ...
}:

{
  xdg.configFile."hypr/hyprland.lua".source =
    config.lib.file.mkOutOfStoreSymlink "/home/ezequiel/.dotfiles/home/hyprland.lua";
  xdg.configFile."uwsm/env".source =
    "${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh";
  services.hyprpaper.enable = true;
  services.hyprpaper.settings = {
    splash = false;
    wallpaper = [
      {
        monitor = "";
        path = "/home/ezequiel/Pictures/Wallpapers/Light/arena.jpg";
      }
    ];
  };
}
