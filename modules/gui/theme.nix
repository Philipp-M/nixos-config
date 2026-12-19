{ inputs, ... }:
{
  flake.modules.nixos.desktop = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [ fira-code source-code-pro ];

    fonts = {
      fontconfig.enable = true;
      fontDir.enable = true;
      enableGhostscriptFonts = true;
      packages = with pkgs; [
        font-awesome
        nerd-fonts.symbols-only
        google-fonts
        material-symbols
      ];
    };
  };

  flake.modules.homeManager.theme = { pkgs, lib, config, ... }:
  let inherit (lib) concatStrings mapAttrsToList mkOption types; in
  {
    imports = [
      (import "${inputs.rycee-nur-expressions}/hm-modules/theme-base16" { inherit pkgs lib config; })
    ];

    options.theme = {
      base16-theme = mkOption {
        type = types.attrs;
        default = {
          # Tomorrow Night by Chris Kempson (http://chriskempson.com)
          name = "Tomorrow-Night";
          colors = lib.mapAttrs (_: rgb: {
            hex.r = builtins.substring 0 2 rgb;
            hex.g = builtins.substring 2 2 rgb;
            hex.b = builtins.substring 4 2 rgb;
          }) {
            base00 = "1d1f21";
            base01 = "282a2e";
            base02 = "373b41";
            base03 = "969896";
            base04 = "b4b7b4";
            base05 = "c5c8c6";
            base06 = "e0e0e0";
            base07 = "ffffff";
            base08 = "cc6666";
            base09 = "de935f";
            base0A = "f0c674";
            base0B = "b5bd68";
            base0C = "8abeb7";
            base0D = "81a2be";
            base0E = "b294bb";
            base0F = "a3685a";
          };
        };
      };
      extraParams = mkOption {
        type = types.attrsOf types.str;
        default = rec {
          fontname = "Iosevka";
          xftfontextra = ":style=Regular";
          fontsize = "16";
          xcursorSize = "32";
          dpi = "100";
          alpha = "0.85"; # background alpha for applications that support it
          alpha-hex = lib.toHexString (builtins.floor (builtins.fromJSON alpha * 255));
        };
      };
    };
    config = {
      fonts.fontconfig.enable = true;
      home.packages = [ pkgs.iosevka ];

      # Home Manager takes a theme source path, so render it at build time.
      programs.bat = {
        enableBase16Theme = false;
        config.theme = lib.mkDefault "HmBase16";
        themes.HmBase16.src = config.lib.theme.compileTemplate {
          name = "hm-bat-theme";
          src = pkgs.fetchurl {
            url = "https://raw.githubusercontent.com/chriskempson/base16-textmate/cab66929126a14acafe37cf9c24c9e700716cd5a/templates/default.mustache";
            hash = "sha256-TzvDREX91C+0OWlEuhroc0LmVoyfoBUK62EsxHI7nyE=";
          };
        };
      };

      lib.theme.compileTemplate = { name, src }:
        pkgs.runCommandLocal name { } ''
          sed '${
            concatStrings ((mapAttrsToList (n: v:
              "s/\\(#\\?\\){{${n}\\(\\:\\?-hex\\)\\?}}/\\1${v.hex.rgb}/;")
              config.theme.base16.colors)
              ++ (mapAttrsToList (n: v: "s/{{${n}}}/${v}/;")
                config.theme.extraParams))
          }' ${src} > $out
        '';
      theme.base16 = config.theme.base16-theme;
    };
  };
}
