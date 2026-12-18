{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.modules.nixos.common = { config, lib, pkgs, ... }: {
    imports = [
      inputs.impermanence.nixosModules.impermanence
      nixos.nix
      nixos.storage
      nixos.virtualisation
      nixos.networking
      nixos.users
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

  flake.modules.nixos.persistent-nix = {
    environment.persistence."/persistent".directories = [ "/nix" ];
    fileSystems."/persistent" = {
      fsType = "xfs";
      neededForBoot = true;
      # Avoid a shutdown dependency on fsck.xfs, normally a no-op.
      noCheck = true;
    };

    # Losing x-initrd.mount at switch-root makes systemd stop /persistent
    # and thus /nix/store too early. https://github.com/systemd/systemd/issues/15266
    systemd.units."persistent.mount" = {
      overrideStrategy = "asDropin";
      text = ''
        [Unit]
        DefaultDependencies=no
      '';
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
}
