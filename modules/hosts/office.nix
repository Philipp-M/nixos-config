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
    imports = [ ./_office-hardware.nix ../../secrets/nix-expressions/office.nix ];

    networking.hostName = "WS02";

    hardware = {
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
    # High-DPI console
    console.font = lib.mkDefault "${pkgs.terminus_font}/share/consolefonts/ter-u28n.psf.gz";

    home-manager.users.philm = { config, ... }:
    let flake = "${config.home.homeDirectory}/dev/personal/dotfiles"; in {
      services.blueman-applet.enable = true;
      programs.fish.shellAliases = {
        # The flake output is office, but the hostname is WS02.
        update-boot = lib.mkForce "nixos-rebuild boot --sudo --flake ${flake}#office";
        upgrade = lib.mkForce "nix flake update --flake ${flake} && nixos-rebuild switch --sudo --flake ${flake}#office";
        update = lib.mkForce "nixos-rebuild switch --sudo --flake ${flake}#office";
      };
    };
  };
}
