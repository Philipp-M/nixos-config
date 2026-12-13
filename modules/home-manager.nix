{ inputs, config, lib, moduleLocation, ... }:
{
  # A group and one of its members can both be imported. Give each exported
  # module a single identity so Home Manager evaluates it only once.
  options.homeModules = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    apply = lib.mapAttrs (name: module: {
      key = "${toString moduleLocation}#homeManager.${name}";
      imports = [ module ];
    });
  };

  config.flake.modules.homeManager = config.homeModules;

  config.flake.modules.nixos.home-manager = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager.useUserPackages = true;
    home-manager.useGlobalPkgs = true;

    home-manager.users.philm = {
      imports = [ config.flake.modules.homeManager.create-directories ];
      programs.home-manager.enable = true;
      xdg.configFile."nixpkgs/config.nix".source = ./system/_nixpkgs-config.nix;
      home.stateVersion = "22.05";
      home.enableNixpkgsReleaseCheck = false;
    };
  };

  config.homeModules.create-directories = { lib, ... }: {
    home.activation.createDirectories = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      # home
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/screenshots/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/wallpaper/

      # development
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/c/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/deep-learning/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/desktop-environment/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/dev-ops/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/gfx/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/haskell/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/python/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/rust/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/rust/playground
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/www/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/www/spa-test/
           $DRY_RUN_CMD mkdir -p $VERBOSE_ARG $HOME/dev/personal/www/frontend-libs/
    '';
  };
}
