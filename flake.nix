{
  description = "My NixOS Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    apple-nerd-fonts = {
      flake = false;
      url = "https://github.com/EzequielRamis/apple-nerd-fonts/releases/download/1.0/apple-nerd.tar.gz";
    };
    whitesur = {
      flake = false;
      # 2022-02-21 release
      url = "github:vinceliuice/WhiteSur-gtk-theme/3dca2b10d0a24bd111119c3eb94df512d7e067f5";
    };
    # my fork
    eww.url = "github:EzequielRamis/eww/css";
    secrets.url = "git+ssh://git@github.com/EzequielRamis/secrets.git";
    secrets.flake = false;
    firefox-scripts = {
      flake = false;
      url = "github:xiaoxiaoflood/firefox-scripts";
    };
    nix-alien.url = "github:thiagokokada/nix-alien";
    helium = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    handy.url = "github:cjpais/Handy";
    nixflix = {
      url = "github:kiriwalawren/nixflix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    emacs-overlay = {
      url = "github:nix-community/emacs-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      home-manager,
      nixpkgs,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      username = "ezequiel";
      hostname = "ramis";

      lib = nixpkgs.lib.extend (
        final: prev: {
          my = import ./lib {
            inherit pkgs inputs;
            lib = final;
          };
        }
      );

      mkPkgs =
        o:
        import nixpkgs (
          {
            config.allowUnfree = true;
            localSystem = { inherit system; };
          }
          // o
        );

      pkgs = mkPkgs {
        overlays = [
          inputs.emacs-overlay.overlays.default
          (final: prev: rec {
            my = lib.my.mapModules ./pkgs (
              p:
              prev.callPackage p {
                inherit inputs;
                inherit (lib) my;
              }
            );
            unstable = mkPkgs { };
            eww = inputs.eww.packages.${system}.default;
            helium = inputs.helium.packages.${system}.default;
            wine = prev.wine.override {
              vulkanSupport = true;
              openglSupport = true;
            };
            nix-alien = inputs.nix-alien.packages.${system}.default;
          })
        ];
      };

      extraSpecialArgs = {
        inherit
          pkgs
          system
          hostname
          username
          inputs
          ;
        inherit secrets;
        inherit (lib) my;
      };

      nixConfig = import ./system/configuration.nix (extraSpecialArgs // { inherit lib; });

      secrets = import inputs.secrets { inherit pkgs; };

    in
    rec {
      nixosConfigurations.${hostname} = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          nixConfig
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              inherit extraSpecialArgs;
              useGlobalPkgs = true;
              useUserPackages = true;
              users.${username} = {
                home.stateVersion = "23.05";
                programs.home-manager.enable = true;
                imports = [
                  inputs.handy.homeManagerModules.default
                ]
                ++ (lib.my.importFrom ./home);
              };
            };
          }
          inputs.handy.nixosModules.default
          { programs.handy.enable = false; }
          inputs.nixflix.nixosModules.default
          (import ./system/nixflix.nix { inherit pkgs lib; })
        ];
      };
      packages.${system}.default = nixosConfigurations.${hostname};
    };
}
