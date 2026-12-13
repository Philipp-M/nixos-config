{ inputs, config, ... }:
let
  inherit (config.flake.modules) homeManager;
in
{
  perSystem = { pkgs, system, ... }:
    let
      # Exercise the exported modules from a separate Home Manager evaluation.
      home = imports: (inputs.home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = imports ++ [{
          home.username = "test";
          home.homeDirectory = "/home/test";
          home.stateVersion = "22.05";
        }];
      }).config;

      headless = home [ homeManager.cli ];
      direct = home [ homeManager.fish homeManager.helix ];
      overlapping = home [ homeManager.cli homeManager.fish ];
    in {
      checks.home-manager =
        assert overlapping.programs.fish.plugins == headless.programs.fish.plugins;
        assert headless.programs.helix.enable && headless.programs.fish.enable;
        assert headless.programs.git.enable && headless.programs.ssh.enable;
        assert headless.programs.starship.enable && headless.programs.tmux.enable;
        assert !headless.services.mpd.enable;
        assert !headless.programs.firefox.enable && !headless.programs.mpv.enable;
        assert !(headless.xdg.configFile ? "niri/config.kdl");
        assert headless.home.activationPackage.drvPath != "";
        assert direct.programs.helix.package == inputs.helix.packages.${system}.default;
        assert builtins.any (plugin: plugin.src == inputs.fzf-fish) direct.programs.fish.plugins;
        assert !direct.programs.git.enable;
        pkgs.runCommand "home-manager-exports" { } "touch $out";
    };
}
