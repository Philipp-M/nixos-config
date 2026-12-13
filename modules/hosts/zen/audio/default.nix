{
  flake.modules.nixos.zen-audio = { config, lib, pkgs, ... }:
  let
    motu = "alsa_output.usb-MOTU_UltraLite-mk5_UL5LFF562C-00.pro-output-0";
    # LSP's native backend needs an explicit client clock to match zen's server.
    client = pkgs.writeText "zen-lsp-client.conf" ''
      context.properties = { default.clock.rate = ${
        toString
          config.services.pipewire.extraConfig.pipewire."92-low-latency"."context.properties"."default.clock.rate"
      } }
      context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert support.* = support/libspa-support }
      context.modules = [
        { name = libpipewire-module-rt flags = [ ifexists nofail ] }
        { name = libpipewire-module-protocol-native }
        { name = libpipewire-module-metadata }
        { name = libpipewire-module-client-node }
        { name = libpipewire-module-adapter }
      ]
    '';
    control = pkgs.writeShellApplication {
      name = "zen-audio";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.systemd
        pkgs.git
        pkgs.util-linux
        pkgs.pipewire
      ];
      runtimeEnv = {
        ZEN_AUDIO_PROFILES = "${./profiles}";
        LSP_BIN = "${pkgs.lsp-plugins}/bin";
        LSP_CLIENT_CONFIG = client;
        PIPEWIRE_LIB = "${lib.getLib pkgs.pipewire}/lib/libpipewire-0.3.so.0";
      };
      text = builtins.readFile ./control.sh;
    };

    processorService = processor: {
      Unit = {
        Description = "zen-audio-${processor}";
        Requires = [ "pipewire.service" ];
        After = [ "pipewire.service" ];
        PartOf = [ "pipewire.service" "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${control}/bin/zen-audio run ${processor} --headless";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    services = {
      zen-audio-headphones = processorService "headphones";
      zen-audio-speaker-eq = processorService "speaker-eq";
      zen-audio-speakers = processorService "speakers";
    };
  in
  {
    services.pipewire = {
      extraConfig = {
        pipewire."92-low-latency" = {
          "context.properties" = {
            "default.clock.rate" = 192000;
            "default.clock.quantum" = 1024;
            # 32 frames at 192 kHz allows only 0.167 ms per processing cycle.
            "default.clock.min-quantum" = 1024;
            "default.clock.max-quantum" = 8192;
          };
          "context.modules" = [
            {
              "name" = "libpipewire-module-rt";
              "args" = {
                "rt.prio" = 88;
                "rlimits.enabled" = true;
                "rtportal.enabled" = true;
                "rtkit.enabled" = true;
              };
              "flags" = [
                "ifexists"
                "nofail"
              ];
            }
            { "name" = "libpipewire-module-portal"; }
            { "name" = "libpipewire-module-spa-node-factory"; }
            { "name" = "libpipewire-module-link-factory"; }
          ];
        };
        pipewire."60-zen-bus"."context.modules" = [
          {
            name = "libpipewire-module-loopback";
            args = {
              "audio.position" = [
                "FL"
                "FR"
              ];
              "capture.props" = {
                "node.name" = "zen_audio";
                "media.class" = "Audio/Sink";
                "node.description" = "Zen Audio";
                "priority.session" = 2000;
              };
              "playback.props" = {
                "node.name" = "zen_audio.raw";
                "node.autoconnect" = false;
                "stream.dont-remix" = true;
              };
            };
          }
        ];
        jack."92-low-latency" = {
          "jack.properties" = {
            "rt.prio" = 88;
            "node.latency" = "1024/192000";
            "jack.show-monitor" = true;
            "jack.merge-monitor" = true;
            "jack.show-midi" = true;
            "jack.fix-midi-events" = true;
          };
        };
      };

      wireplumber.extraConfig."50-motu"."monitor.alsa.rules" = [
        {
          matches = [{ "device.name" = "alsa_card.usb-MOTU_UltraLite-mk5_UL5LFF562C-00"; }];
          actions.update-props = {
            "api.alsa.use-acp" = true;
            "api.alsa.use-ucm" = false;
            "api.acp.probe-rate" = 192000;
            "api.acp.auto-profile" = false;
            "api.acp.pro-channels" = 10;
            "device.profile" = "pro-audio";
          };
        }
        {
          matches = [{ "node.name" = "~alsa_output.usb-MOTU_UltraLite-mk5_.*"; }];
          actions.update-props."api.alsa.period-size" = 1024;
        }
      ];
      wireplumber.extraConfig."51-zen-bluetooth-audio" = {
        "monitor.bluez.properties" = {
          # Keep the normal headset/speaker roles as well as receiving phone audio.
          "bluez5.roles" = [
            "a2dp_sink"
            "a2dp_source"
            "bap_sink"
            "bap_source"
            "hfp_hf"
            "hfp_ag"
          ];
        };
        "monitor.bluez.rules" = [
          {
            matches = [{ "node.name" = "~bluez_input.*"; }];
            # WirePlumber connects phone playback to the current default sink.
            # zen_audio already feeds both the headphones and speakers.
            actions.update-props."bluez5.media-source-role" = "playback";
          }
        ];
      };

      wireplumber.extraScripts."zen-routing.lua" = builtins.readFile ./routing.lua;
      wireplumber.extraConfig."60-zen-routing" = {
        "zen-audio.routes" = [
          # Headphone EQ → MOTU 1/2
          { output = "zen_audio.raw:output_FL"; input = "zen_headphone_eq:in_l"; }
          { output = "zen_audio.raw:output_FR"; input = "zen_headphone_eq:in_r"; }
          { output = "zen_headphone_eq:out_l"; input = "${motu}:playback_AUX0"; }
          { output = "zen_headphone_eq:out_r"; input = "${motu}:playback_AUX1"; }

          # Speaker EQ → crossover → MOTU 3/4
          { output = "zen_audio.raw:output_FL"; input = "zen_speaker_eq:in_l"; }
          { output = "zen_audio.raw:output_FR"; input = "zen_speaker_eq:in_r"; }
          { output = "zen_speaker_eq:out_l"; input = "zen_crossover:in_l"; }
          { output = "zen_speaker_eq:out_r"; input = "zen_crossover:in_r"; }
          { output = "zen_crossover:out_l"; input = "${motu}:playback_AUX2"; }
          { output = "zen_crossover:out_r"; input = "${motu}:playback_AUX3"; }

          # Optional tweeters → MOTU 5/6
          { output = "zen_crossover:band7l"; input = "${motu}:playback_AUX4"; tweeters = true; }
          { output = "zen_crossover:band7r"; input = "${motu}:playback_AUX5"; tweeters = true; }
        ];
        "wireplumber.components" = [{ name = "zen-routing.lua"; type = "script/lua"; provides = "custom.zen-routing"; }];
        "wireplumber.profiles".main."custom.zen-routing" = "required";
      };
    };

    home-manager.users.philm = {
      services.easyeffects.enable = lib.mkForce false;
      home.packages = [ control ];
      systemd.user.services = services;
    };
    system.build.zen-audio = pkgs.linkFarm "zen-audio" (
      [{ name = "bin"; path = "${control}/bin"; } { name = "profiles"; path = ./profiles; }]
      ++ map
        (name: {
          name = "systemd/user/${name}.service";
          path = config.home-manager.users.philm.xdg.configFile."systemd/user/${name}.service".source;
        })
        (lib.attrNames services)
    );
  };
}
