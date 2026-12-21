{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos homeManager;
in
{
  flake.modules.nixos.gui = { pkgs, ... }: {
    imports = [
      inputs.nix-snapd.nixosModules.default
      nixos.desktop
      nixos.niri
      nixos.mpv
      nixos.graphics
      nixos.photogrammetry
      nixos.games
    ];

    home-manager.users.philm.imports = [ homeManager.gui ];

    services.flatpak.enable = true;
    services.snap.enable = true;
    services.teamviewer.enable = true;
    programs.thunderbird.enable = true;

    environment.interactiveShellInit = ''
      alias google-chrome='google-chrome-stable'
    '';

    environment.systemPackages = with pkgs; [
      # Browsers
      chromium
      google-chrome
      firefox
      (brave.override { vulkanSupport = true; })
      tor-browser
      ff2mpv

      # Development
      android-studio
      mongodb-compass
      hotspot
      sqlitebrowser
      vscode

      # Devices
      better-adb-sync
      droidcam
      gparted
      scrcpy

      # Documents
      pandoc
      calibre
      libreoffice
      texliveFull
      xournalpp

      # Communication
      signal-desktop
      discord
      slack
      zoom-us
      fractal
      telegram-desktop

      # Files and transfers
      nextcloud-client
      qdirstat
      filezilla
      transmission_4-gtk
      qbittorrent

      # Credentials and wallets
      keepassxc
      monero-gui
    ];
  };

  flake.modules.homeManager.gui = { pkgs, ... }: {
    imports = with homeManager; [
      alacritty
      blender
      kitty
      desktop-environment
      firefox
      zen-browser
      mpv
      zed-editor
    ];

    programs.obs-studio = {
      enable = true;
      plugins = [ pkgs.obs-studio-plugins.wlrobs pkgs.obs-studio-plugins.obs-pipewire-audio-capture pkgs.obs-studio-plugins.droidcam-obs ];
    };
    programs.zathura = {
      enable = true;
      options = {
        page-cache-size = 50;
        page-thumbnail-size = 16777216;
      };
    };
  };

  flake.modules.nixos.games = { pkgs, ... }: {
    programs.steam = {
      enable = true;
      gamescopeSession.enable = true;
    };

    environment.systemPackages = with pkgs; [
      ryubing
      winetricks
      protontricks
      unityhub
      steam-run
    ];
  };
}
