{ inputs, config, ... }:
let
  inherit (config.flake.modules.homeManager) theme;
in
{
  flake.modules.nixos.fish = { pkgs, ... }: {
    programs.fish.enable = true;
    users.users.philm.shell = pkgs.fish;
  };

  flake.modules.homeManager.fish = { pkgs, config, ... }:
    let dotfiles = "${config.home.homeDirectory}/dev/personal/dotfiles"; in {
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
        upgrade = "nix flake update --flake ${dotfiles} && nixos-rebuild switch --sudo --flake ${dotfiles}";
        update = "nixos-rebuild switch --sudo --flake ${dotfiles} --log-format internal-json -v -L &| ${pkgs.nix-output-monitor}/bin/nom --json; return $pipestatus[1]";
        update-boot = "nixos-rebuild boot --sudo --flake ${dotfiles}";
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

  flake.modules.homeManager.starship = { pkgs, lib, config, ... }: {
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

  flake.modules.homeManager.tmux = {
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

  flake.modules.homeManager.zellij = { config, ... }: {
    imports = [ theme ];

    programs.zellij = {
      enable = true;

      settings = with config.theme.base16.colors; {
        theme = "base16";
        themes.base16 = {
          fg = "#${base05.hex.rgb}";
          bg = "#${base00.hex.rgb}";
          black = "#${base00.hex.rgb}";
          red = "#${base08.hex.rgb}";
          green = "#${base0B.hex.rgb}";
          yellow = "#${base0A.hex.rgb}";
          blue = "#${base0D.hex.rgb}";
          magenta = "#${base0E.hex.rgb}";
          cyan = "#${base0C.hex.rgb}";
          white = "#${base05.hex.rgb}";
          orange = "#${base09.hex.rgb}";
        };

        scroll_buffer_size = 1000000;
        show_startup_tips = false;
        ui.pane_frames.rounded_corners = true;
      };
    };
  };
}
