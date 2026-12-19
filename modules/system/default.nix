{ config, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.modules.nixos.common = { config, lib, pkgs, ... }: {
    imports = [
      nixos.nix
      nixos.storage
      nixos.virtualisation
      nixos.networking
      nixos.home-manager
      nixos.secrets
      nixos.hardware

      nixos.cli
      nixos.gui
      nixos.audio
      nixos.voice-control
    ];

    nixpkgs.hostPlatform = "x86_64-linux";
    # Use the systemd-boot EFI boot loader.
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;
    boot.loader.systemd-boot.memtest86.enable = true;

    boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback.out ];
    boot.kernelModules = [ "v4l2loopback" ];

    # Members of wheel can run sudo without a password.
    security.polkit.enable = true;
    security.sudo.enable = true;
    security.sudo.wheelNeedsPassword = false;

    users.users.philm = {
      uid = 1000;
      isNormalUser = true;
      extraGroups = [
        "input"
        "uinput"
        "audio"
        "dialout"
        "networkmanager"
        "systemd-journal"
        "adbusers"
        "realtime"
        "video"
        "power"
        "wheel" # Enable ‘sudo’ for the user.
        "docker"
      ];
    };
    users.extraGroups.vboxusers.members = [ "philm" ];

    system.stateVersion = "22.11";

    # Select internationalisation properties.
    i18n.defaultLocale = "en_IE.UTF-8";

    console.keyMap = "colemak";
    boot.kernelParams = [ "fbcon=font:VGA8x16" ];

    # Set your time zone.
    time.timeZone = "Europe/Vienna";
    hardware.graphics = {
      enable = true;
      # Enable 32-bit dri support for steam
      enable32Bit = true;
      extraPackages32 = lib.mkBefore [ pkgs.pkgsi686Linux.libva ];
    };
  };

  flake.modules.nixos.storage = { pkgs, ... }: {
    services.udisks2.enable = true;

    environment.systemPackages = with pkgs; [
      exfat
      rdup
      sanoid
      ntfs3g
      woeusb
      borgbackup
      smartmontools
      rdfind
      rclone
    ];
  };

  flake.modules.nixos.virtualisation = { pkgs, ... }: {
    nixpkgs.overlays = [
      (final: prev: { qemu = prev.qemu.override { smbdSupport = true; }; })
    ];

    virtualisation = {
      docker = {
        enable = true;
        daemon.settings.features.buildkit = true;
      };
      virtualbox.host = {
        enable = true;
        enableHardening = false;
        enableExtensionPack = true;
      };
    };

    environment.systemPackages = with pkgs; [
      quickemu
      spice-gtk
      docker-compose
    ];
  };

  flake.modules.nixos.networking = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      kubo
      openvpn
    ];

    networking.useDHCP = false;
    # debugging of local webservices from external devices like smartphones
    networking.firewall.allowedTCPPorts = [ 80 443 8080 8081 8000 8001 3000 6600 7201 ];
    networking.firewall.allowedUDPPorts = [ 80 443 8080 8081 8000 8001 3000 6600 7201 ];
    networking.firewall.allowedTCPPortRanges = [{ from = 1714; to = 1764; }];
    networking.firewall.allowedUDPPortRanges = [{ from = 1714; to = 1764; }];

    # Enable the OpenSSH daemon.
    services.openssh = {
      enable = true;
      settings.PermitRootLogin = "yes";
      settings.X11Forwarding = true;
    };
    services.vnstat.enable = true;
  };
}
