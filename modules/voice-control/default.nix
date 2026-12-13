{ inputs, ... }:
{
  flake.modules.nixos.voice-control = { pkgs, ... }: {
    imports = [ ./_service.nix ];

    services.voiceControl = {
      whisrsSrc = inputs.whisrs;
      enable = true;
      user = "philm";

      midi = {
        port = "Ampero Control";
        commandNote = 48;
        germanNote = 52;
        enterNote = 50;
        dictationNote = 53;
      };

      whisperCommand = {
        useGpu = false;
        pollMs = 40;
        audioMs = 600;
        vadMs = 100;
        startupMs = 0;
      };
    };

    services.voiceControl.commands = {
      default = {
        left = "${pkgs.niri-unstable}/bin/niri msg action focus-column-left";
        right = "${pkgs.niri-unstable}/bin/niri msg action focus-column-right";
        up = "${pkgs.niri-unstable}/bin/niri msg action focus-window-or-workspace-up";
        down = "${pkgs.niri-unstable}/bin/niri msg action focus-window-or-workspace-down";
        launch = "${pkgs.niri-unstable}/bin/niri msg action spawn -- \"rofi\" \"-show\" \"run\"";
        kitty = "${pkgs.niri-unstable}/bin/niri msg action spawn -- kitty";
        enter = "key enter";

        overview = "${pkgs.niri-unstable}/bin/niri msg action toggle-overview";
        firefox = "focus_app firefox";

        maximize = "${pkgs.niri-unstable}/bin/niri msg action maximize-window-to-edges";
        fullscreen = "${pkgs.niri-unstable}/bin/niri msg action fullscreen-window";

        copy = "key ctrl+c";
        paste = "key ctrl+v";

        play = "key x:XF86AudioPlay";
        pause = "key x:XF86AudioPause";
      };

      modes = {
        overview = {
          priority = 100;
          match.overview = true;

          commands = {
            left = "${pkgs.niri-unstable}/bin/niri msg action focus-column-left";
            right = "${pkgs.niri-unstable}/bin/niri msg action focus-column-right";
            up = "${pkgs.niri-unstable}/bin/niri msg action focus-workspace-up";
            down = "${pkgs.niri-unstable}/bin/niri msg action focus-workspace-down";
          };
        };

        rofi = {
          priority = 90;

          match = {
            overview = false;
            layerNamespace = "^rofi$";
          };

          commands = {
            abort = "key esc";
          };
        };

        terminal = {
          priority = 60;

          match = {
            overview = false;
            appId = "kitty|foot|alacritty|wezterm|ghostty";
          };

          commands = {
            copy = "key ctrl+shift+c";
            paste = "key ctrl+shift+v";
          };
        };

        helix = {
          priority = 80;

          match = {
            overview = false;
            process = "^(hx|helix).*";
          };

          commands =
            let
              aliases = words: action: builtins.listToAttrs
                (map (name: { inherit name; value = action; }) words);
            in
            {
              insert = "key esc; key i";
              undo = "key esc; key u";
              redo = "key esc; key shift+u";
              escape = "key esc";
              "select all" = "key esc; key shift+5";

            }
            // aliases [ "goto" "go to" "go-to" "go too" "go two" "go to definition" "definition" ]
              "key esc; key g; key d"
            // aliases [ "back" "beck" "backward" "backwards" "go back" "jump back" ]
              "key esc; key ctrl+o"
            // aliases [ "into" "in to" "in-to" "forward" "forwards" "go forward" "jump forward" ]
              "key esc; key ctrl+i"
            // aliases [ "up" "half page up" "half-page up" "page up" ]
              "key esc; key ctrl+u"
            // aliases [ "down" "half page down" "half-page down" "page down" ]
              "key esc; key ctrl+d";
        };

        firefox = {
          priority = 50;

          match = {
            overview = false;
            appId = "firefox";
          };

          commands = {
            back = "key alt+left";
            forward = "key alt+right";
            next = "key ctrl+tab";
            previous = "key ctrl+shift+tab";
            reload = "key ctrl+s";
            new = "key ctrl+f";
            close = "key ctrl+w";
          };
        };
      };
    };
  };
}
