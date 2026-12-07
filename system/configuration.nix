{
  pkgs,
  lib,
  hostname,
  username,
  secrets,
  ...
}:
{
  imports = [ ./hardware-configuration.nix ];

  nix = {
    package = pkgs.nixVersions.latest;
    # the keep-* options are set due to nix-direnv
    extraOptions = ''
      experimental-features = nix-command flakes
      keep-outputs = true
      keep-derivations = true
    '';
    settings.trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "cm-idris2-pkgs.cachix.org-1:YB2oJSEsD5oMJjAESxolC2GQtE6B5I6jkWhte2gtXjk="
    ];
    settings.substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://cm-idris2-pkgs.cachix.org"
    ];
  };
  nixpkgs.config.allowUnfree = true;

  boot.loader.grub.enable = true;
  boot.loader.grub.device = "nodev";
  boot.loader.grub.efiSupport = true;
  boot.loader.grub.gfxmodeEfi = "3840x2160";
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "${hostname}"; # Define your hostname.

  # Set your time zone.
  time.timeZone = "America/Argentina/Buenos_Aires";

  networking.networkmanager.enable = true;
  networking.firewall.enable = false;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.supportedLocales = [
    "en_US.UTF-8/UTF-8"
    "es_AR.UTF-8/UTF-8"
  ];
  console = {
    font = "Lat2-Terminus16";
    keyMap = "es";
  };

  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;
  hardware.graphics.extraPackages32 = with pkgs.pkgsi686Linux; [ libva ];
  environment.sessionVariables.LD_LIBRARY_PATH = [ "/run/opengl-driver/lib" ];

  # https://codeberg.org/ezemtsov/ewm/issues/250
  environment.sessionVariables.__EGL_EXTERNAL_PLATFORM_CONFIG_DIRS = toString (
    pkgs.runCommand "egl-platform-legacy-only" { } ''
      mkdir -p $out
      cp ${pkgs.egl-wayland}/share/egl/egl_external_platform.d/10_nvidia_wayland.json $out/
      cp ${pkgs.egl-gbm}/share/egl/egl_external_platform.d/15_nvidia_gbm.json $out/
      cp ${pkgs.egl-x11}/share/egl/egl_external_platform.d/20_nvidia_xcb.json $out/
      cp ${pkgs.egl-x11}/share/egl/egl_external_platform.d/20_nvidia_xlib.json $out/
    ''
  ); # omit $out/09_nvidia_wayland2.json

  hardware.bluetooth.enable = true;

  hardware.nvidia.open = false;
  hardware.nvidia.branch = "legacy_580";

  # rgb and mouse
  hardware.i2c.enable = true;

  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.sane-airscan ];
  };

  environment.variables = {
    NIXOS_OZONE_WL = "1";
  };

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  security.rtkit.enable = true;
  services = {
    xserver.videoDrivers = [ "nvidia" ];
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };
    # Enable CUPS to print documents.
    printing.enable = true;
    printing.drivers = [
      pkgs.gutenprint
      pkgs.gutenprintBin
    ];
    avahi.enable = true;
    avahi.nssmdns4 = true;

    ratbagd.enable = true;

    gvfs.enable = true;
    udisks2.enable = true;
    devmon.enable = true;

    # Enable the OpenSSH daemon.
    openssh.enable = true;

    # ssd
    fstrim.enable = true;

    gnome.at-spi2-core.enable = true;
    gnome.gnome-keyring.enable = true;

    # gaming
    samba = {
      enable = true;
      winbindd.enable = true;
    };

    blueman.enable = true;

    keyd = {
      enable = true;
      keyboards = {
        default = {
          ids = [ "*" ];
          settings = {
            main = {
              capslock = "layer(capslock)";
            };
            "capslock:M" = {
              h = "left";
              j = "down";
              k = "up";
              l = "right";
              backspace = "delete";
            };
          };
        };
      };
    };

    # Dead simple TTY-based auto-login setup for Hyprland
    xserver.displayManager.lightdm.enable = false; # Disable default display manager (ensure no other DMs are enabled)
    getty.autologinUser = "${username}"; # Auto-login user on boot
    smartd.enable = true;
    smartd.autodetect = true;
  }
  // secrets.services;

  environment.loginShellInit = ''
    if uwsm check may-start; then
        exec uwsm start hyprland.desktop
    fi
  '';

  fonts = {
    packages = with pkgs; [
      fira-code
      twitter-color-emoji
      emacs-all-the-icons-fonts
      my.apple-nerd-fonts
      cm_unicode
      bakoma_ttf
      lmmath
      lmodern
      corefonts
      google-fonts
      symbola
    ];
    fontconfig = {
      defaultFonts = {
        emoji = [ "Twitter Color Emoji" ];
        monospace = [
          "LigaSF Mono Nerd Font"
          "FiraCode"
        ];
        serif = [
          "New York Small"
          "New York Medium"
          "New York Large"
          "New York Extra Large"
        ];
        sansSerif = [
          "SF Pro Text"
          "SF Pro Display"
        ];
      };
    };
  };

  virtualisation.docker.enable = true;
  virtualisation.virtualbox.host.enable = true;
  users.extraGroups.vboxusers.members = [ "${username}" ];

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "i2c"
      "audio"
      "scanner"
      "lp"
      "docker"
      "gamemode"
      "kvm"
      "input"
      "media"
    ]; # Enable ‘sudo’ for the user.
    initialPassword = "";
  };

  programs.gdk-pixbuf.modulePackages = [ pkgs.librsvg ];

  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;
  environment.pathsToLink = [
    "/share/zsh"
    "/share/applications"
    "/share/xdg-desktop-portal"
  ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    neovim
    curl
    wget
    git
    man-pages
    man-pages-posix
  ];

  documentation.dev.enable = true;

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = null;
  };

  # fixes gtk
  programs.dconf.enable = true;

  programs.gamemode.enable = true;

  programs.steam = {
    enable = true;
    package = pkgs.steam.override { extraPkgs = (pkgs: with pkgs; [ gamemode ]); };
  };

  programs.nix-ld.enable = true;

  programs.ydotool.enable = true;

  # security.pam.loginLimits = [
  #   {
  #     domain = "*";
  #     type = "hard";
  #     item = "memlock";
  #     value = "unlimited";
  #   }
  #   {
  #     domain = "*";
  #     type = "soft";
  #     item = "memlock";
  #     value = "unlimited";
  #   }
  # ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.05"; # Did you read the comment?
}
