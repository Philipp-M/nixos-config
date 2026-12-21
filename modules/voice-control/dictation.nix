{
  flake.modules.nixos.voice-control = {
    services.voiceControl.dictation = {
      quantization = "q5_0";
      flashAttention = true;
      enableLlm = false;
      # Keep Whisper unprompted; command vocabulary lives in contextual regexes.
      vocabulary = [ ];
      transforms = [
        {
          name = "short-utterance";
          excludeLanguages = [ "de" ];
          pattern = ''(?s)^\s*(\S+(?:\s+\S+){0,2})\s*$'';
          replace = "$1";
          lowercase = true;
          wholeSessionOnly = true;
        }
        {
          name = "short-utterance-trailing-dots";
          pattern = ''(?s)^\s*(\S*?(?:\s+\S+?){0,2}?)\.+\s*$'';
          replace = "$1";
          wholeSessionOnly = true;
        }
        {
          name = "colmap-name";
          pattern = ''(?i)\b(?:call|core|carl|col)[\s,–—-]+mapp?\b'';
          replace = "Colmap";
        }
        {
          name = "droix-name";
          pattern = ''(?i)\bdraw(?:[\s_,–—-]*|[\s,]+(?:dash|minus)[\s,]+)x\b'';
          replace = "droix";
        }
        {
          name = "droix-phonetic-name";
          pattern = ''(?i)\bd['’‘]?r['’‘]?o['’‘]?i['’‘]?(?:c['’‘]?s|x)\b'';
          replace = "droix";
        }
        {
          name = "spoken-hashtag";
          pattern = ''(?i)\bhash[ -]?tag\b[\t ,]*'';
          replace = "#";
          afterModes = true;
        }
        {
          name = "spoken-identifier-punctuation";
          pattern = ''(?is)^(.*\b(?:slash|dash|minus|dot|colon|under[ -]?score)\b.*)$'';
          replace = "$1";
          spokenPunctuation = "identifier";
          afterModes = true;
        }
      ];

      modes = let
        usageAlias = {
          name = "usage-alias";
          pattern = ''(?i)^\s*you(?:r|['’]re)\s+such(?:\s+a)?[.!?]?\s*$'';
          replace = "/usage\n";
        };
      in {
        terminal = {
          priority = 50;
          match = {
            overview = false;
            appId = "^(kitty|foot|alacritty|wezterm|ghostty)$";
          };
          transforms = import ./_terminal-transforms.nix;
        };

        codex = {
          priority = 85;
          match = {
            overview = false;
            process = "^(codex|codex-cli)$";
          };
          transforms = [
            usageAlias
            {
              name = "slash-command";
              pattern = ''(?i)^\s*(status|usage|model|permissions|review|compact|diff|mention|mcp|skills|apps|plugins|help|new|resume|fork|init|feedback|logout|quit)[.!?]?\s*$'';
              replace = "/$1\n";
              lowercase = true;
            }
          ];
        };

        claude = {
          priority = 85;
          match = {
            overview = false;
            process = "^claude$";
          };
          transforms = [
            usageAlias
            {
              name = "slash-command";
              pattern = ''(?i)^\s*(status|usage|model|permissions|review|compact|diff|mcp|help|new|resume|fork|init|feedback|quit|clear|context|config|settings|memory|plan|tasks|agents|doctor|cost|copy|rewind|branch|effort|plugin)[.!?]?\s*$'';
              replace = "/$1\n";
              lowercase = true;
            }
          ];
        };

        helix = {
          priority = 80;
          match = {
            overview = false;
            process = "^(hx|helix)$";
          };
          transforms = [
            {
              name = "insert-mode";
              pattern = ''(?i)^\s*insert[.!?]?\s*$'';
              replace = "\\k{esc}i";
            }
            {
              name = "append-mode";
              pattern = ''(?i)^\s*append[.!?]?\s*$'';
              replace = "\\k{esc}a";
            }
            {
              name = "goto";
              pattern = ''(?i)^\s*(?:goto|go[ -]?to)[.!?]?\s*$'';
              replace = "\\k{esc}gd";
            }
            {
              name = "search";
              pattern = ''(?i)^\s*(?:find|search)\s+(.+?)\s*$'';
              replace = "\\k{esc}/$1";
            }
            {
              name = "open-search";
              pattern = ''(?i)^\s*(?:find|search)[.!?]?\s*$'';
              replace = "\\k{esc}/";
            }
          ];
        };

        firefox = {
          priority = 50;
          match = {
            overview = false;
            appId = "firefox";
          };
          transforms = [
            {
              name = "find";
              pattern = ''(?i)^\s*(?:find|search)\s+(.+?)\s*$'';
              replace = "\\k{ctrl+e}\\w{150}$1";
            }
            {
              name = "open-find";
              pattern = ''(?i)^\s*(?:find|search)[.!?]?\s*$'';
              replace = "\\k{ctrl+e}\\w{150}";
            }
          ];
        };
      };
    };

    services.voiceControl.llmContext = {
      default = ''
        Preserve the speaker's language and wording.
        Never translate.
        Correct only likely speech-recognition errors.
      '';

      modes = {
        overview = {
          priority = 100;
          match.overview = true;

          context = ''
            The user is interacting with the niri overview.
            Terms are likely related to windows, workspaces and applications.
          '';
        };
        terminal = {
          priority = 50;

          match = {
            overview = false;
            appId = "kitty|foot|alacritty|wezterm|ghostty";
          };

          context = ''
            The focused application is a terminal.

            Prefer interpreting ambiguous speech as common shell commands, Unix utilities,
            development tools, Nix/NixOS commands, Rust tooling, Git commands and identifiers.

            Commands and tools commonly intended include:
            hx
            z
            cd
            ls
            pwd
            mkdir
            rm
            mv
            cp
            ln
            cat
            less
            tail
            watch
            find
            fd
            rg
            grep
            sed
            awk
            jaq
            curl
            wget
            ssh
            scp
            rsync
            htop
            nvtop
            systemctl
            journalctl
            dmesg
            ps
            kill
            pkill
            cargo
            cargo check
            cargo build
            cargo run
            cargo test
            cargo watch
            rustc
            rustup
            nix
            nix build
            nix develop
            nix shell
            nix run
            nix log
            nix flake
            nix flake check
            nix flake update
            nixos-rebuild
            deploy
            git
            git status
            git diff
            git add
            git commit
            git push
            git pull
            git fetch
            git switch
            git checkout
            git rebase
            git log
            niri
            niri msg
            whisrs
            aseqdump
            llama-server

            In particular:
            - "H X", "H ex", or similar likely means "hx".
            - "H top" likely means "htop".
            - "NV top", "N V top", or similar likely means "nvtop".
            - "R G" likely means "rg".
            - "F D" likely means "fd".
            - "JAC", "jack", or similar may mean "jaq" when used as a shell command.
            - "Z <name>" or "zee <name>" or "c <name>"  likely means the zoxide command "z <name>".
            - Preserve flags beginning with "-" or "--".
            - Preserve paths, filenames, package names, Git branches and Rust identifiers.
            - Prefer lowercase command names.
            - Do not expand a short command into explanatory prose.
          '';
        };

        codex = {
          priority = 85;
          match = {
            overview = false;
            process = "^(codex|codex-cli)$";
          };

          context = "The user is dictating into Codex.";
        };

        claude = {
          priority = 85;
          match = {
            overview = false;
            process = "^claude$";
          };

          context = "The user is dictating into Claude Code.";
        };

        helix = {
          priority = 80;
          match = {
            overview = false;
            process = "^(hx|helix)$";
          };

          context = ''
            The user is editing text or source code in Helix.
            Prefer exact technical terminology, identifiers, filenames,
            programming-language syntax and capitalization.
            Do not rewrite code-like text into natural prose.
          '';
        };

        rofi = {
          priority = 90;
          match.layerNamespace = "^rofi$";

          context = ''
            The user is interacting with the Rofi application launcher.
            The transcription may contain application names, executable names
            or short search terms.
          '';
        };

        firefox = {
          priority = 50;
          match = {
            overview = false;
            appId = "firefox";
          };

          context = ''
            The user is in Firefox.
            The transcription may contain website names, URLs, search terms
            or text intended for a web page.
          '';
        };
      };
    };
  };
}
