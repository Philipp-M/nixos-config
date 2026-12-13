{ config, lib, pkgs, modulesPath, ... }:
let
  persistent = "/persistent";
  realityscan-unwrapped = pkgs.stdenvNoCC.mkDerivation {
    pname = "realityscan-unwrapped";
    version = "2.1.1.1";

    src = pkgs.requireFile {
      name = "RealityScan-2.1.1.deb";
      sha256 = "sha256-2ClHuaPkQr1l5D/Y2kXDotp4ENAl2o30U+b3vZAoI3U=";
      message = ''
        Download the Linux installer from https://www.realityscan.com/linux,
        then add it to the Nix store with:

          nix-store --add-fixed sha256 RealityScan-2.1.1.deb
      '';
    };

    nativeBuildInputs = [ pkgs.dpkg ];

    unpackPhase = ''
      dpkg-deb -x $src .
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -a opt usr $out/
      # Debian's postinst normally installs this configuration. Without it,
      # CrossOver loses its build metadata and bottle defaults.
      cp $out/opt/realityscan/share/crossover/data/realityscan.conf \
        $out/opt/realityscan/etc/realityscan.conf
      runHook postInstall
    '';

    dontFixup = true;
  };

  realityscan = pkgs.buildFHSEnv {
    pname = "realityscan";
    version = realityscan-unwrapped.version;
    executableName = "realityscan-cli";
    runScript = "/opt/realityscan/bin/realityscan-cli";

    extraBuildCommands = ''
      mkdir -p $out/opt/realityscan
      # Debian uses a different SONAME for the same libpcap ABI.
      ln -s ${lib.getLib pkgs.libpcap}/lib/libpcap.so.1 $out/usr/lib64/libpcap.so.0.8
    '';

    extraInstallCommands = ''
      ln -s realityscan-cli $out/bin/realityscan
      install -Dm644 ${pkgs.makeDesktopItem {
        name = "realityscan";
        desktopName = "RealityScan";
        exec = "realityscan %F";
        icon = "realityscan";
        categories = [ "Graphics" "3DGraphics" ];
        startupWMClass = "realityscan.exe";
      }}/share/applications/realityscan.desktop $out/share/applications/realityscan.desktop
      install -Dm644 ${realityscan-unwrapped}/opt/realityscan/share/icons/256x256/crossover.png \
        $out/share/icons/hicolor/256x256/apps/realityscan.png
    '';

    extraBwrapArgs = [
      "--ro-bind"
      "${realityscan-unwrapped}/opt/realityscan"
      "/opt/realityscan"
    ];

    profile = ''
      export CX_ROOT=/opt/realityscan
      export GI_TYPELIB_PATH="/usr/lib/girepository-1.0''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
      export LD_LIBRARY_PATH="/run/opengl-driver/lib:/run/opengl-driver-32/lib:/usr/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    '';

    targetPkgs = pkgs: with pkgs; [
      alsa-lib
      atk
      cups
      dbus
      desktop-file-utils
      fontconfig
      freetype
      gdk-pixbuf
      glib
      gobject-introspection
      gnutls
      gst_all_1.gst-plugins-base
      gst_all_1.gstreamer
      gtk3
      harfbuzz
      krb5
      liberation_ttf
      libgphoto2
      libglvnd
      libpcap
      libpulseaudio
      libunwind
      libusb1
      libxkbcommon
      ocl-icd
      openssl
      pango
      pcsclite
      perl
      (python3.withPackages (ps: [ ps.dbus-python ps.pycairo ps.pygobject3 ]))
      sensible-utils
      systemd
      vte
      vulkan-loader
      wayland
      xdg-utils
      libx11
      libxcomposite
      libxcursor
      libxext
      libxfixes
      libxi
    ];
  };

in
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    ../../configuration.nix
    (import ../../secrets/nix-expressions/zen.nix { inherit persistent; })
    ../../modules/gpu-unlock.nix
    ./audio
  ];

  hardware = {
    cpu.amd.updateMicrocode = true;
    enableRedistributableFirmware = true;
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings.General.Name = config.networking.hostName;
    };
    xpadneo.enable = true;
    nvidia = {
      gpuUnlock = {
        enable = true;
        targets = [ "0000:2d:00.0" ];
      };
      open = true;
    };
    nvidia-container-toolkit.enable = true;
  };

  virtualisation.docker.enableNvidia = true;

  boot = {
    initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "uas" "sd_mod" ];
    kernel.sysctl."vm.swappiness" = lib.mkForce 1;
    kernel.sysctl."vm.vfs_cache_pressure" = 200;
    kernelParams = [
      "nordrand"
      "amd_iommu=fullflush"
      "preempt=full"
      "initcall_blacklist=simpledrm_platform_driver_init"
      "nvme_core.default_ps_max_latency_us=0"
      "pcie_aspm=off"
      "pcie_port_pm=off"
    ];
    supportedFilesystems = [ "ntfs" "zfs" ];
    zfs.requestEncryptionCredentials = false;
    zfs.package = pkgs.zfs_unstable;
    zfs.forceImportRoot = true;
    # kernelPackages = pkgs.linuxPackages_6_1;
    extraModulePackages = [ config.boot.kernelPackages.zenpower ];
    kernelModules = [ "kvm-amd" "snd-seq" "snd-rawmidi" "snd-virmidi" ];
    blacklistedKernelModules = [ "snd-pcsp" "snd-hda-intel" ]; # don't use anything else than the audio interface, this just adds up noise...
    loader.systemd-boot = {
      consoleMode = "max";
      memtest86.enable = true;
    };

    # Bluetooth
    extraModprobeConfig = ''
      options bluetooth disable_ertm=1
      options zfs l2arc_noprefetch=0 l2arc_write_boost=33554432 l2arc_write_max=16777216 zfs_arc_min=0 zfs_arc_max=2147483648
    '';
  };

  # optimize kernel for low-latency audio
  powerManagement.cpuFreqGovernor = "performance";
  musnix.enable = true;

  # disk configuration
  # root on tmpfs and persistence via impermanence

  fileSystems = {
    "${persistent}" = {
      device = "/dev/disk/by-uuid/380825df-720f-4f14-bf5e-cf448c723131";
      fsType = "xfs";
      neededForBoot = true;
    };
    "/nix/var/nix/builds" = {
      device = "none";
      fsType = "tmpfs";
      options = [ "defaults" "mode=755" ];
      depends = [ "/nix" ];
    };
    "/boot" = { device = "/dev/disk/by-uuid/90D9-9D03"; fsType = "vfat"; };
    # impermanence doesn't support yet direct bind mounts (without the path prefix on the persistent device)
    "/home/philm/Music" = { device = "/data/media/Music"; fsType = "none"; options = [ "bind" ]; depends = [ "/data/media" ]; };
    "/data/games" = { device = "data/games"; fsType = "zfs"; neededForBoot = true; };
    "/data/media" = { device = "data/media"; fsType = "zfs"; };
    "/data/datasets" = { device = "data/datasets"; fsType = "zfs"; };
    "/data/backup" = { device = "data/backup"; fsType = "zfs"; };
    "/data/audio" = { device = "data/audio"; fsType = "zfs"; };
    "/data/photos" = { device = "data/photos"; fsType = "zfs"; };
    # "/tank/media" = { device = "tank/media"; fsType = "zfs"; neededForBoot = true; };
    "/home/philm/Photos" = { device = "/data/photos"; fsType = "none"; options = [ "bind" ]; depends = [ "/data/photos" ]; };
    # root on tmpfs
    "/" = { device = "none"; fsType = "tmpfs"; options = [ "defaults" "size=64G" "mode=755" ]; };
  };

  # persistent state

  environment.persistence."${persistent}" = {
    hideMounts = true;
    directories = [
      "/nix"
      "/var/log"
      "/var/lib/nixos"
      "/var/lib/blueman"
      "/var/lib/cups/ppd"
      "/var/lib/bluetooth"
      "/var/lib/systemd/coredump"
      "/var/lib/docker"
      "/var/lib/ollama"
      "/var/lib/llama-cpp"
      "/var/lib/snapd"
      "/var/lib/snap"
      "/var/snap"
      "/snap"
      "/var/lib/teamviewer"
      "/var/lib/NetworkManager"
      "/var/lib/flatpak"
      "/var/lib/vnstat"
      "/etc/NetworkManager/system-connections"
    ];
    files = [
      "/etc/machine-id"
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key.pub"
      "/var/lib/cups/subscriptions.conf"
      "/var/lib/cups/printers.conf"
    ];
    users.philm = {
      directories = [
        "dev"
        # tmp folder, persistent, but not backed up
        "tmp"
        "wallpaper"
        "Screenshots"
        "windows-11"
        "Downloads"
        "Desktop"
        "Pictures"
        "Documents"
        "Videos"
        "Audio"
        "VirtualBox VMs"
        "Bitwig Studio"
        "SteamLibrary"
        "Calibre Library"
        "Unity"
        "Android"
        "Arduino"
        "ollama"
        "snap"
        { directory = ".gnupg"; mode = "0700"; }
        { directory = ".ssh"; mode = "0700"; }
        { directory = ".local/share/keyrings"; mode = "0700"; }
        ".codex"
        ".claude"
        ".config/blender"
        ".config/calibre"
        ".config/cantata"
        ".config/Cantata"
        ".config/chromium"
        ".config/google-chrome"
        ".config/cosmic"
        ".config/dconf"
        ".config/discord"
        ".config/easyeffects"
        ".config/Element"
        ".config/gtk-2.0"
        ".config/gtk-3.0"
        ".config/gtk-4.0"
        ".config/kdeconnect"
        ".config/opencode"
        ".config/zed"
        ".config/StardewValley"
        ".config/qBittorrent"
        ".config/Signal"
        ".config/syncthing"
        ".config/yabridgectl"
        ".config/FreeCAD"
        ".config/gh"
        ".config/heroic"
        ".config/Google"
        ".config/Slack"
        ".config/BraveSoftware"
        ".config/Renoise"
        ".config/REAPER"
        ".config/Ryujinx"
        ".config/unity3d/velocidrone"
        ".config/loopers"
        ".config/tree-sitter"
        ".config/obs-studio"
        ".config/teamviewer"
        ".config/chatgpt"
        ".local/share/mpd"
        ".local/share/easyeffects"
        ".local/share/rofi"
        ".local/share/flatpak"
        ".local/share/zathura"
        ".local/share/nix"
        ".local/share/qBittorrent"
        ".local/share/Steam"
        ".local/share/cantata"
        ".local/share/fish"
        ".local/share/zoxide"
        ".local/share/chatgpt"
        ".local/share/teamviewer15"
        ".local/share/TelegramDesktop"
        ".local/share/Midinous"
        ".local/share/velocidrone"
        ".local/state/wireplumber"
        ".local/state/cosmic-comp"
        ".BitwigStudio"
        ".cache/TeamViewer"
        ".cache/nix" # avoid unnecessary fetching
        ".cache/nvidia" # avoid unnecessary computation
        ".cache/Google" # Android studio takes a long time otherwise
        ".cache/cantata" # avoid redownloading covers
        ".cache/pop-launcher"
        ".cache/fontconfig"
        ".gradle"
        ".realityscan"
        ".android"
        ".var/app"
        ".vst"
        ".vst3"
        ".gnome"
        ".steam"
        ".cargo"
        ".mozilla"
        ".thunderbird"
        ".wine"
        ".xmonad"
      ];
      files = [
        ".cache/helix/helix.log"
        ".npmrc"
        ".nvidia-settings-rc"
        ".netrc"
      ];
    };
  };

  swapDevices = [{ device = "/dev/disk/by-uuid/c44661f2-5dfb-4f7d-854e-4d3ebd4eabdd"; }];

  networking = {
    hostId = "80e43ffd";
    hostName = "zen";
    nameservers = [ "1.1.1.1" "8.8.8.8" ];
    networkmanager = {
      enable = true;
      dns = "none";
    };
    interfaces = {
      enp38s0.useDHCP = true;
      enp39s0.useDHCP = true;
      wlo1.useDHCP = false;
    };
  };

  services.samba = {
    enable = true;
    nsswins = true;
    winbindd.enable = true;
  };

  # disable virtualbox as it has problems with the rt kernel
  virtualisation.virtualbox.host.enable = lib.mkForce false;
  virtualisation.spiceUSBRedirection.enable = true;

  services.openssh.hostKeys = [
    { path = "${persistent}/etc/ssh/ssh_host_rsa_key"; bits = 2048; type = "rsa"; }
    { path = "${persistent}/etc/ssh/ssh_host_ed25519_key"; type = "ed25519"; }
  ];

  services.kanata.keyboards.default.devices = [
    "/dev/input/by-id/usb-Falbatech_The_Redox_Keyboard-event-kbd" # redox keyboard
    "/dev/input/by-id/usb-Logitech_USB_Receiver-if02-event-mouse" # mouse
    "/dev/input/by-id/usb-Gaming_KB_Gaming_KB-event-kbd"
  ];

  users = let philm-password = builtins.readFile ../../secrets/philm-password; in {
    mutableUsers = false;
    users.philm = {
      initialHashedPassword = philm-password;
      extraGroups = [ "jackaudio" "lpadmin" ];
    };
    users.root.initialHashedPassword = philm-password;
  };

  services.blueman.enable = true;


  # ZFS related
  services.zfs.autoScrub = {
    interval = "Sun *-*-01..07 02:00:00";
    enable = true;
  };
  services.sanoid =
    let
      # templates not working correctly because of kinda broken sanoid config
      # (default values, which aren't overwritten by templates)
      default = {
        daily = 7;
        hourly = 1000; # > one month hourly snapshots
        monthly = 5;
        yearly = 0;
        # frequently
        # TODO with ssd enable this again including the hourly...
        # settings = {
        #   frequent_period = 15;
        #   frequently = 8;
        # };
      };
    in
    {
      enable = true;
      datasets."data/private" = default;
      datasets."data/backup" = default;
      datasets."data/games" = default;
      datasets."data/photos" = default;
      datasets."data/music" = default;
    };

  services.syncthing = {
    enable = true;
    user = "philm";
    dataDir = "/home/philm/";
    configDir = "/home/philm/.config/syncthing";
  };

  services.printing = {
    enable = true;
    drivers = with pkgs; [ hplip ];
  };
  services.avahi.enable = true;
  services.avahi.nssmdns4 = true;
  programs.system-config-printer.enable = true;

  networking.hosts = { "127.0.0.1" = [ "syncthing" ]; };

  services.nginx.virtualHosts."syncthing".locations."/" = {
    proxyPass = "http://localhost:8384";
    proxyWebsockets = true;
  };

  # don't backup everything in persistent,
  # as not everything is important (over a long period) (i.e. cached things or logs),
  # but may litter the backup partition (many writes)
  systemd.services.backup-persistent = {
    description = "Backups (important stuff of) persistent partition with rsync";
    startAt = "*-*-* *:50:00";
    serviceConfig.Type = "simple";
    wantedBy = [ "multi-user.target" ];
    script = ''
      printf "Started Backup at $(date)\n" >> /var/log/backup-persistent.log
      ${pkgs.rsync}/bin/rsync \
        --delete \
        -av \
        --delete-excluded \
        --exclude /var/lib/systemd \
        --exclude /var/lib/docker \
        --exclude /var/log \
        --exclude /nix \
        --exclude /home/philm/Unity \
        --exclude /home/philm/.rustup \
        --exclude /home/philm/.cache \
        --exclude /home/philm/.cargo \
        --exclude /home/philm/.gradle \
        --exclude /home/philm/.android \
        --exclude /home/philm/.npmrc \
        --exclude /home/philm/.xmonad \
        --filter=':- .gitignore' \
        --filter=':- .npmignore' \
        --filter=':- .ignore' ${persistent}/ \
        /data/backup/zen/ 2>&1 >> /var/log/backup-persistent.log
      printf "Finished Backup at $(date)\n\n" >> /var/log/backup-persistent.log
    '';
  };

  systemd.services.hd-idle = {
    description = "HD spin down daemon";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.hd-idle}/bin/hd-idle -i 180 -c ata";
    };
  };

  services.xserver = {
    dpi = 110;
    videoDrivers = [ "nvidia" ];
    deviceSection = ''
      Option "TripleBuffer" "on"
    '';
  };

  home-manager.users.philm = {
    modules.mpd.enable = true;
    modules.gui.desktop-environment.wallpaperPath = "/home/philm/wallpaper/current";
    services.blueman-applet.enable = true;
    modules.gui.firefox.nvidiaHardwareDecoding = true;
    home.sessionVariables = {
      LIBVA_DRIVER_NAME = "nvidia";
    };
  };

  # reduce jobs, as otherwise a lot of swapping occurs (which I guess slows down the building process)
  nix.settings.max-jobs = lib.mkDefault 1;
  # High-DPI console
  console.font =
    lib.mkDefault "${pkgs.terminus_font}/share/consolefonts/ter-u28n.psf.gz";

  environment.systemPackages = with pkgs; [
    (import ../../secrets/nix-expressions/toggle-light.nix { inherit pkgs; })
    (import ../../secrets/nix-expressions/toggle-bright-light.nix { inherit pkgs; })
    qjackctl
    roomeqwizard
    libjack2
    guitarix
    lingot
    mpc
    carla
    jack2
    blender
    nvidia-vaapi-driver
    # heroic
    arduino
    shntool
    flac
    cuetools
    # arduino-core
    arduino-cli
    nvtopPackages.full
    factorio
  ];
}
