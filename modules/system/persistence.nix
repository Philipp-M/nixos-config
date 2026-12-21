{ inputs, ... }:
{
  flake.modules.nixos.persistence = {
    imports = [ inputs.impermanence.nixosModules.impermanence ];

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

    environment.persistence."/persistent" = {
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
          ".config/calibre"
          ".config/blender"
          ".config/cantata"
          ".config/Cantata"
          ".config/chromium"
          ".config/google-chrome"
          ".config/zen"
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
  };
}
