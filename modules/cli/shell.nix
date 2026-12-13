{ inputs, ... }:
{
  flake.modules.nixos.fish = { pkgs, ... }: {
    programs.fish.enable = true;
    users.users.philm.shell = pkgs.fish;
  };

  homeModules.fish = { pkgs, lib, config, ... }: {
    home.sessionVariables.FLAKE = lib.mkDefault "${config.home.homeDirectory}/dev/personal/dotfiles";
    programs.fish = {
      enable = true;
      plugins = [{ name = "fzf"; src = inputs.fzf-fish; }];
      functions.spawn = ''
        nohup $argv >/dev/null 2>&1 </dev/null &
        disown $last_pid
      '';
      shellInit = ''
        set fish_greeting ""

        set -gx PATH $HOME/.cargo/bin/ $PATH
        set -gx PATH $HOME/.npm/global/bin/ $PATH
        set -gx PATH $HOME/.gem/*/bin/ $PATH
      '';
      shellAliases = {
        # list aliases
        ll = "lsd -Al";
        lt = "lsd -Altr";
        llt = "lsd -Altr --tree";
        lls = "lsd -ArlS --total-size";
        l = "lsd -l";
        o = "xdg-open";
        fdh = "fd -HI";
        # package/dependency management
        nx = "NIXPKGS_ALLOW_UNFREE=1 nix-shell --command fish";
        nxd = "NIXPKGS_ALLOW_UNFREE=1 nix develop --command fish";
        upgrade = "nix flake update --flake $FLAKE && nixos-rebuild switch --sudo --flake $FLAKE";
        update = "nixos-rebuild switch --sudo --flake $FLAKE --log-format internal-json -v -L &| ${pkgs.nix-output-monitor}/bin/nom --json; return $pipestatus[1]";
        update-boot = "nixos-rebuild boot --sudo --flake $FLAKE";
        enter = "cd"; # TODO make this fancy with nix-shell and nix develop
        # shortcuts for changing the directory
        cdate = "date +%Y%m%d%H%M";
        # useful shortcuts
        lsblka = "lsblk --output NAME,LABEL,UUID,SIZE,MODEL,MOUNTPOINT,FSTYPE";
        rsyncp = "rsync --info=progress2";
        sudoe = "sudo -E";
        tree = "tree -C";
        gdiff = "git diff --no-index";
      };
    };
  };

  homeModules.starship = { pkgs, lib, config, ... }: {
    programs.starship = {
      enable = true;
      settings = {
        add_newline = false;
        directory.truncation_length = 8;
        cmd_duration = {
          min_time = 10;
          show_milliseconds = true;
        };
        time.disabled = false;
      };
    };

    # Don't scan ~: stat() on network mounts can hang indefinitely.
    xdg.configFile."starship-home.toml".source = (pkgs.formats.toml { }).generate "starship-home.toml"
      (lib.recursiveUpdate config.programs.starship.settings {
        format = "$username$hostname$shlvl$directory$cmd_duration$line_break$jobs$battery$time$status$os$shell$character";
        directory.truncate_to_repo = false;
      });
    xdg.configFile."fish/conf.d/starship-home.fish".text = lib.mkIf config.programs.fish.enable ''
      function __starship_home --on-event fish_prompt
          set -gx STARSHIP_CONFIG ${lib.escapeShellArg "${config.xdg.configHome}/starship.toml"}
          test "$PWD" != "$HOME"; or set -gx STARSHIP_CONFIG ${lib.escapeShellArg "${config.xdg.configHome}/starship-home.toml"}
      end
    '';
  };

  homeModules.tmux = {
    programs.tmux = {
      enable = true;
      extraConfig = ''
        set-window-option -g xterm-keys on
        set -sg escape-time 0
        set -g mouse on
        set -g default-terminal "alacritty"
        set-option -ga terminal-overrides "alacritty:Tc"
      '';
    };
  };
}
