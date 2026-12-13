{
  flake.modules.nixos.nvidia = { pkgs, ... }: {
    imports = [ ./_gpu-unlock.nix ];
    hardware.nvidia-container-toolkit.enable = true;
    environment.systemPackages = [ pkgs.nvtopPackages.full ];
    services.xserver.videoDrivers = [ "nvidia" ];

    home-manager.users.philm = {
      modules.gui.firefox.nvidiaHardwareDecoding = true;
      home.sessionVariables.LIBVA_DRIVER_NAME = "nvidia";
    };
  };

  flake.modules.nixos.battery = { lib, ... }: {
    powerManagement.cpuFreqGovernor = lib.mkDefault "powersave";

    services.thermald.enable = true;
    services.upower.enable = true;
    services.tlp = {
      enable = true;
      settings = {
        START_CHARGE_THRESH_BAT0 = 40;
        STOP_CHARGE_THRESH_BAT0 = 80;
      };
    };

    home-manager.users.philm.services.cbatticon = {
      enable = true;
      commandCriticalLevel = ''notify-send "battery critical!"'';
    };
    home-manager.users.philm.services.xembed-sni-proxy.enable = true;
    home-manager.users.philm.programs.mpv.config.profile = "gpu-low";
  };

  flake.modules.nixos.hardware = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      acpi
      lm_sensors
      lshw
      memtester
      pciutils
      powertop
      usbutils
    ];

    services.kanata = {
      enable = true;
      keyboards.default = {
        # devices are configured in modules/hosts/
        # TODO extend kanata to automatically recognize input devices, autorestart/map devices if they connect/disconnect etc.
        config = ''
          (defsrc
            mlft mrgt mmid mfwd
            esc  1    2    3    4    5    6    7    8    9    0    -    =    bspc
            tab  q    w    f    p    g    j    l    u    y    ;    [    ]    \
            caps a    r    s    t    d    h    n    e    i    o    '    ret
            lsft z    x    c    v    b    k    m    ,    .    /    rsft
            lctl lmet lalt           spc            ralt rmet cmp rctl
          )
          (deflayer colemak
            mlft mrgt mmid @metaextra
            esc  1    2    3    4    5    6    7    8    9    0    -    =    bspc
            @xcp q    w    f    p    g    j    l    u    y    ;    [    ]    \
            esc a    r    s    t    d    h    n    e    i    o    '    ret
            lsft z    x    c    v    b    k    m    ,    .    /    rsft
            lctl lmet lalt           spc            ralt rmet cmp rctl
          )
          (defalias xcp (tap-hold-press 300 300 tab lmet))
          (defalias metaextra (tap-hold-press 300 300 mfwd lmet))
        '';
      };
    };
  };
}
