{ inputs, config, ... }:
let
  inherit (config.flake.modules) nixos;
  persistent = "/persistent";
in
{
  flake.nixosConfigurations.zen = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.common
      nixos.persistent-nix
      nixos.personal-login
      nixos.nvidia
      nixos.audio-production
      nixos.mpd
      nixos.zen-audio
      nixos.zen
    ];
  };

  flake.modules.nixos.zen = { config, lib, pkgs, modulesPath, ... }: {
    imports = [
      (modulesPath + "/installer/scan/not-detected.nix")
      (import ../../../secrets/nix-expressions/zen.nix { inherit persistent; })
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
    };

    # Keep --runtime=nvidia for existing containers alongside CDI.
    virtualisation.docker.enableNvidia = true;

    boot = {
      initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "uas" "sd_mod" "nvidia_drm" ];
      # Start alongside udev after the GPU reset so disk discovery can proceed.
      initrd.systemd.services.gpu-unlock = lib.mkIf config.hardware.nvidia.gpuUnlock.enable {
        wants = [ "modprobe@nvidia_drm.service" ];
        before = [ "modprobe@nvidia_drm.service" ];
      };
      kernel.sysctl."vm.swappiness" = lib.mkForce 1;
      kernel.sysctl."vm.vfs_cache_pressure" = 200;
      kernelParams = [
        "nordrand"
        "amd_iommu=fullflush"
        "preempt=full"
        "video=efifb:auto"
        "nvme_core.default_ps_max_latency_us=0"
        "pcie_aspm=off"
        "pcie_port_pm=off"
      ];
      supportedFilesystems = [ "ntfs" "zfs" ];
      zfs.requestEncryptionCredentials = false;
      zfs.package = pkgs.zfs_unstable;
      zfs.forceImportRoot = true;
      zfs.forceImportAll = true;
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

    # The manager default also covers mounts, but skips oneshot services.
    systemd.settings.Manager.DefaultTimeoutStartSec = "40s";
    systemd.packages = [
      (pkgs.writeTextDir "lib/systemd/system/service.d/start-timeout.conf" ''
        [Service]
        TimeoutStartSec=${config.systemd.settings.Manager.DefaultTimeoutStartSec}
      '')
    ];

    # disk configuration
    # root on tmpfs and persistence via impermanence

    fileSystems = {
      "${persistent}".device = "/dev/disk/by-uuid/380825df-720f-4f14-bf5e-cf448c723131";
      "/nix/var/nix/builds" = {
        device = "none";
        fsType = "tmpfs";
        options = [ "defaults" "mode=755" ];
        depends = [ "/nix" ];
      };
      "/boot" = { device = "/dev/disk/by-uuid/90D9-9D03"; fsType = "vfat"; };
      # Neither the data pool nor its bind mounts should be required for boot.
      # impermanence doesn't support yet direct bind mounts (without the path prefix on the persistent device)
      "/home/philm/Music" = { device = "/data/media/Music"; fsType = "none"; options = [ "bind" "nofail" ]; depends = [ "/data/media" ]; };
      "/data/games" = { device = "data/games"; fsType = "zfs"; options = [ "nofail" ]; };
      "/data/media" = { device = "data/media"; fsType = "zfs"; options = [ "nofail" ]; };
      "/data/datasets" = { device = "data/datasets"; fsType = "zfs"; options = [ "nofail" ]; };
      "/data/backup" = { device = "data/backup"; fsType = "zfs"; options = [ "nofail" ]; };
      "/data/audio" = { device = "data/audio"; fsType = "zfs"; options = [ "nofail" ]; };
      "/data/photos" = { device = "data/photos"; fsType = "zfs"; options = [ "nofail" ]; };
      # "/tank/media" = { device = "tank/media"; fsType = "zfs"; neededForBoot = true; };
      "/home/philm/Photos" = { device = "/data/photos"; fsType = "none"; options = [ "bind" "nofail" ]; depends = [ "/data/photos" ]; };
      # root on tmpfs
      "/" = { device = "none"; fsType = "tmpfs"; options = [ "defaults" "size=64G" "mode=755" ]; };
    };

    # persistent state

    environment.persistence."${persistent}" = {
      hideMounts = true;
      directories = [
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
      networkmanager.enable = false;
      useNetworkd = true;
      interfaces.enp39s0.ipv4.addresses = [{ address = "192.168.0.2"; prefixLength = 24; }];
      defaultGateway = { address = "192.168.0.1"; interface = "enp39s0"; };
    };

    services.samba = {
      enable = true;
      nsswins = true;
      winbindd.enable = true;
    };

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

    users.users.philm.extraGroups = [ "jackaudio" "lpadmin" ];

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
      deviceSection = ''
        Option "TripleBuffer" "on"
      '';
    };

    home-manager.users.philm = {
      modules.gui.desktop-environment.wallpaperPath = "/home/philm/wallpaper/current";
      services.blueman-applet.enable = true;
    };

    # reduce jobs, as otherwise a lot of swapping occurs (which I guess slows down the building process)
    nix.settings.max-jobs = lib.mkDefault 1;

    environment.systemPackages = with pkgs; [
      (import ../../../secrets/nix-expressions/toggle-light.nix { inherit pkgs; })
      (import ../../../secrets/nix-expressions/toggle-bright-light.nix { inherit pkgs; })
      nvidia-vaapi-driver
      # heroic
      arduino
      # arduino-core
      arduino-cli
      factorio
    ];
  };
}
