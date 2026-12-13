{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
in
{
  flake.modules.nixos.cli = { pkgs, ... }: {
    imports = [ nixos.fish nixos.git nixos.helix nixos.development ];
    programs.command-not-found.enable = false;
    home-manager.users.philm.imports = [ homeManager.cli ];

    environment.systemPackages = with pkgs; [
      # Shell, files and search
      asciinema
      bat
      dust
      fasd
      fd
      file
      fzf
      grex
      lsd
      mdcat
      parallel
      rcm
      ripgrep
      ripgrep-all
      tealdeer
      zoxide

      # Processes and performance
      bandwhich
      bottom
      htop
      hyperfine
      killall
      procs
      progress
      reptyr

      # Data and archives
      brotli
      cabextract
      jaq
      p7zip
      unixtools.xxd
      unrar
      unzip
      yq
      zip

      # Network and object storage
      awscli2
      (callPackage ./_s7cmd.nix { })
      minio-client
      wget

      # Cryptography and checksums
      b3sum
      openssl
      rage

      # Media
      ffmpeg-full
      playerctl
      v4l-utils
      yt-dlp
    ];
  };

  homeModules.cli = {
    imports = with homeManager; [
      inputs.nix-index-database.homeModules.nix-index
      fish
      git
      helix
      ssh
      starship
      tmux
    ];

    home.sessionVariables.EDITOR = "hx";
    programs.nix-index.enable = true;
    programs.nushell.enable = true;
    programs.zoxide.enable = true;
    programs.bat.enable = true;
    programs.zellij.enable = true;
  };
}
