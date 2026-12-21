{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.nixosConfigurations.office = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.common
      nixos.nvidia
      nixos.office
    ];
  };

  flake.modules.nixos.office = { config, lib, pkgs, ... }: {
    imports = [ ../../secrets/nix-expressions/office.nix ];

    networking.hostName = "WS02";

    virtualisation.oci-containers.backend = "docker";

    hardware = {
      cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
      enableRedistributableFirmware = true;
      bluetooth.enable = true;
      nvidia = {
        videoAcceleration = true;
        package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
        open = false;
        modesetting.enable = true;
        powerManagement.enable = true;
        forceFullCompositionPipeline = true;
      };
    };

    boot = {
      initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" "sd_mod" "sr_mod" ];
      kernelModules = [ "kvm-intel" ];
      kernelParams = [
        "pci=nomsi"
        "nvidia_drm.fbdev=1"
        "nordrand"
        "preempt=full"
        "nomodeset"
        "nvidia.NVreg_EnableGpuFirmware=0"
        "initcall_blacklist=simpledrm_platform_driver_init"
      ];
      supportedFilesystems = [ "ntfs" ];
      # Bluetooth
      extraModprobeConfig = ''
        options bluetooth disable_ertm=1
      '';
    };

    fileSystems = {
      "/" = { device = "/dev/disk/by-uuid/73460429-94ea-47cb-a5d4-eef3ed6b366d"; fsType = "ext4"; };
      "/boot" = { device = "/dev/disk/by-uuid/2B66-0E14"; fsType = "vfat"; };
      "/media/Data" = { device = "/dev/disk/by-uuid/fbf98990-3943-45c2-b11b-6f8bf8db66f5"; fsType = "btrfs"; };
    };
    swapDevices = [{ device = "/dev/disk/by-uuid/d853a460-d85f-48c0-9b85-50cc22dcc8c2"; }];

    powerManagement.cpuFreqGovernor = lib.mkDefault "powersave";

    networking.interfaces.enp0s31f6.useDHCP = true;
    networking.interfaces.wlp5s0.useDHCP = false;
    networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
    networking.networkmanager.enable = true;
    # networking.networkmanager.dns = "none";

    services.kanata.keyboards.default.devices = [
      "/dev/input/by-id/usb-Logitech_USB_Receiver-if02-event-kbd"
      # "/dev/input/by-id/usb-Logitech_USB_Keyboard-event-kbd"
      # "/dev/input/by-id/usb-Input_Club_Infinity_Ergodox_QMK-event-kbd" # ergodox infinity keyboard
      "/dev/input/by-id/usb-Logitech_USB_Receiver-if02-event-mouse" # mouse
    ];
    services.voiceControl.whisperCommand.enable = false;
    services.voiceControl.mouse.enable = true;

    environment.systemPackages = with pkgs; [
      remmina
      otb
      # nomachine-client
    ];

    services.xserver = {
      dpi = 110;
      screenSection = ''
        DefaultDepth 24
        Option "RegistryDwords" "PerfLevelSrc=0x3322; PowerMizerDefaultAC=0x1"
        Option "TripleBuffer" "True"
        Option "Stereo" "0"
        Option "nvidiaXineramaInfoOrder" "DP-4, DP-2"
        Option "metamodes" "DP-4: nvidia-auto-select +0+0 { ForceFullCompositionPipeline=On }, DP-2: nvidia-auto-select +3840+0 { ForceFullCompositionPipeline=On }"
        Option "SLI" "Off"
        Option "MultiGPU" "Off"
        Option "BaseMosaic" "off"
      '';
      deviceSection = ''
        Option "TripleBuffer" "on"
      '';
    };

    nix.settings.max-jobs = lib.mkDefault 12;

    home-manager.users.philm = { config, ... }:
    let dotfiles = "${config.home.homeDirectory}/dev/personal/dotfiles"; in {
      services.blueman-applet.enable = true;
      programs.fish.shellAliases = {
        # The flake output is office, but the hostname is WS02.
        update-boot = lib.mkForce "nixos-rebuild boot --sudo --flake ${dotfiles}#office";
        upgrade = lib.mkForce "nix flake update --flake ${dotfiles} && nixos-rebuild switch --sudo --flake ${dotfiles}#office";
        update = lib.mkForce "nixos-rebuild switch --sudo --flake ${dotfiles}#office";
      };
    };
  };
}
