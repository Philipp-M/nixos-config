{ inputs, config, ... }:
{
  flake.modules.nixos.audio = { pkgs, ... }: {
    imports = [ inputs.musnix.nixosModules.default ];

    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      # Compatibility shims, adjust according to your needs
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;
    };
    services.udev = {
      enable = true;
      extraRules = ''
        DEVPATH=="/devices/virtual/misc/cpu_dma_latency", OWNER="root", GROUP="audio", MODE="0660"
      '';
    };

    nixpkgs.overlays = [
      (final: prev: {
        bitwig-studio = prev.bitwig-studio.overrideAttrs (finalAttrs: oldAttrs: {
          version = "6.0.11";
          src = prev.fetchurl {
            name = "bitwig-studio-${finalAttrs.version}.deb";
            url = "https://www.bitwig.com/dl/Bitwig%20Studio/${finalAttrs.version}/installer_linux";
            hash = "sha256-rnr/Z8y6klKrU2gT5/XT+sRryl/HZZZ04n565L0HPEw=";
          };
        });
      })
    ];

    environment.systemPackages = with pkgs; [
      # Routing and control
      a2jmidid
      crosspipe
      pavucontrol
      qpwgraph

      # Production and notation
      bitwig-studio
      giada
      gmetronome
      lilypond-with-fonts
      musescore
      reaper
      renoise
      wineWow64Packages.yabridge
      yabridge
      yabridgectl

      # Music library
      cantata
      flacon
      demucs-rs
      picard
    ];
  };

  flake.modules.nixos.audio-production = { pkgs, ... }: {
    # optimize kernel for low-latency audio
    powerManagement.cpuFreqGovernor = "performance";
    musnix.enable = true;

    environment.systemPackages = with pkgs; [
      qjackctl
      roomeqwizard
      libjack2
      guitarix
      lingot
      carla
      jack2
      shntool
      flac
      cuetools
    ];
  };

  flake.modules.nixos.mpd = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.mpc ];
    home-manager.users.philm.imports = [ config.flake.modules.homeManager.mpd ];
  };

  flake.modules.homeManager.mpd = { pkgs, ... }: {
    services.mpd = {
      enable = true;
      musicDirectory = "~/Music";
      network.listenAddress = "any";
      extraConfig = ''
        audio_output {
          type            "pipewire"
          name            "pipewire"
        }
        playlist_plugin {
          name "cue"
          enabled "false"
        }
        input_cache {
          size "1 GB"
        }
        auto_update "yes"
      '';
    };
    systemd.user.services.mpd-mpris = {
      Service = {
        Type = "simple";
        # awful hack
        ExecStart = "${pkgs.writeShellScriptBin "delay-mpd-dris" "${pkgs.coreutils}/bin/sleep 1 && ${pkgs.mpd-mpris}/bin/mpd-mpris"}/bin/delay-mpd-dris";
      };
      Unit.PartOf = [ "mpd.socket" "mpd.service" ];
      Install.WantedBy = [ "mpd.socket" "mpd.service" ];
    };
  };
}
