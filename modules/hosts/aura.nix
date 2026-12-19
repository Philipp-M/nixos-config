{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos;
  persistent = "/persistent";
in
{
  flake.nixosConfigurations.aura = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.common
      nixos.persistence
      nixos.personal-login
      nixos.battery
      nixos.aura
    ];
  };

  flake.modules.nixos.aura = { config, lib, pkgs, ... }: {
    nix.settings.max-jobs = lib.mkDefault 4;

    boot = {
      initrd.availableKernelModules = [ "xhci_pci" "thunderbolt" "nvme" "usb_storage" "sd_mod" ];
      kernelModules = [ "kvm-intel" ];
    };

    hardware = {
      enableRedistributableFirmware = true;
      graphics = {
        extraPackages = with pkgs; [
          intel-media-driver
          libvdpau-va-gl
        ];
        extraPackages32 = with pkgs.pkgsi686Linux; [ intel-media-driver ];
      };
      cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
    };

    networking = {
      hostId = "4f842b6c";
      hostName = "aura";
      interfaces.wlp0s20f3.useDHCP = true;
      nameservers = [ "1.1.1.1" "8.8.8.8" ];
      # networkmanager.dns = "none";
      networkmanager.enable = true;
      hosts = { "127.0.0.1" = [ "syncthing" ]; };
    };

    services.xserver.videoDrivers = [ "modesetting" ];
    services.xserver.deviceSection = ''
      Option "DRI" "2"
      Option "TearFree" "true"
    '';

    environment.sessionVariables = {
      LIBVA_DRIVER_NAME = "iHD";
    };

    fileSystems = {
      "${persistent}".device = "/dev/disk/by-uuid/0dd94b8f-2cb0-40cc-b444-e301efe30f12";
      "/boot" = { device = "/dev/disk/by-uuid/CB84-48C8"; fsType = "vfat"; };
      # root on tmpfs
      "/" = { device = "none"; fsType = "tmpfs"; options = [ "defaults" "size=32G" "mode=755" ]; };
    };

    services.syncthing = {
      enable = true;
      user = "philm";
      dataDir = "/home/philm/";
      configDir = "/home/philm/.config/syncthing";
    };

    services.nginx.virtualHosts."syncthing".locations."/" = {
      proxyPass = "http://localhost:8384";
      proxyWebsockets = true;
    };

    services.kanata.keyboards.default.devices = [ "/dev/input/by-path/platform-i8042-serio-0-event-kbd" ];

    services.openssh.hostKeys = [
      { path = "${persistent}/etc/ssh/ssh_host_rsa_key"; bits = 4096; type = "rsa"; }
      { path = "${persistent}/etc/ssh/ssh_host_ed25519_key"; type = "ed25519"; }
    ];
  };
}
