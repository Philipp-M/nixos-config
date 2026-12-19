{ config, ... }:
let
  inherit (config.flake.modules.homeManager) theme;
in
{
  flake.modules.homeManager.firefox = { pkgs, lib, config, ... }:
  let
    addonId = "s3-console@local";

    manifest = pkgs.writeTextDir "manifest.json" (builtins.toJSON {
      manifest_version = 3;
      name = "S3 Console";
      version = "1.0";
      browser_specific_settings.gecko.id = addonId;
      omnibox.keyword = "s3";
      background.scripts = [ "background.js" ];
    });

    background = pkgs.writeTextDir "background.js" ''
      browser.omnibox.setDefaultSuggestion({ description: "Open AWS S3 Console" });

      browser.omnibox.onInputEntered.addListener(input => {
        const path = input.trim().replace(/^s3:\/\//, "");
        const [bucket, ...keyParts] = path.split("/");
        if (!bucket) return;

        const key = keyParts.join("/");
        const page = key === "" || key.endsWith("/") ? "buckets" : "object";
        const url = new URL("https://s3.console.aws.amazon.com/s3/");
        url.pathname += page + "/" + encodeURIComponent(bucket);
        url.search = "?prefix=" + encodeURIComponent(key);
        browser.tabs.update({ url: url.href });
      });
    '';

    s3ConsoleAddon = pkgs.runCommand "firefox-s3-console" {
      nativeBuildInputs = [ pkgs.zip ];
      passthru.addonId = addonId;
    } ''
      extensions="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
      mkdir -p "$extensions"
      zip -j "$extensions/${addonId}.xpi" \
        ${manifest}/manifest.json \
        ${background}/background.js
    '';
  in
  {
    imports = [ theme ];

    options.modules.gui.firefox.nvidiaHardwareDecoding = lib.mkEnableOption
      "NVIDIA VA-API decoding (disables Firefox's RDD sandbox)";

     config.programs.firefox = {
      enable = true;
      # Use the Firefox command, desktop entry and window ID expected by the desktop configuration.
      package = pkgs.firefox-devedition.overrideAttrs (old: {
        desktopItem = old.desktopItem.override {
          name = "firefox";
          exec = "${old.meta.mainProgram} --name firefox %U";
          startupWMClass = "firefox";
        };
        buildCommand = old.buildCommand + ''
          ln -s ${old.meta.mainProgram} "$out/bin/firefox"
        '';
        makeWrapperArgs = old.makeWrapperArgs ++ [
          "--set" "MOZ_APP_LAUNCHER" "firefox"
          "--set" "MOZ_APP_REMOTINGNAME" "firefox"
        ] ++ lib.optionals config.modules.gui.firefox.nvidiaHardwareDecoding [
          # NVIDIA's VA-API bridge needs access blocked by the decoder sandbox.
          "--set" "MOZ_DISABLE_RDD_SANDBOX" "1"
          "--set" "LIBVA_DRIVER_NAME" "nvidia"
          "--set" "NVD_BACKEND" "direct"
        ];
      });
      configPath = ".mozilla/firefox";
      policies = {
        PDFjs.Enabled = false;
        Handlers = {
          mimeTypes."application/pdf" = {
            action = "useSystemDefault";
            ask = false;
          };
          extensions.pdf = {
            action = "useSystemDefault";
            ask = false;
          };
        };
      };

      profiles = {
        default = {
          # Developer Edition selects this name in profiles.ini.
          name = "dev-edition-default";
          path = "default";
          isDefault = true;
          extensions.packages = [ s3ConsoleAddon ];
          userChrome = ''
            /* Don't hide my booksmark bar in fullscreen! */
            #PersonalToolbar {
                visibility: unset !important;
            }
          '';
          settings = {
            # Load the locally built S3 Console add-on at startup.
            "xpinstall.signatures.required" = false;
            "extensions.autoDisableScopes" = 0;
            "browser.safebrowsing.appRepURL" = "";
            "browser.startup.page" = 3;
            "browser.fullscreen.autohide" = false;
            "browser.tabs.tabMinWidth" = 30;
            "browser.urlbar.speculativeConnect.enabled" = false;
            "devtools.theme" = "${config.theme.base16.kind}";
            "dom.battery.enabled" = false;
            "dom.webgpu.enabled" = true;
            "extensions.pocket.enabled" = false;
            "general.smoothScroll" = false;
            "geo.enabled" = false;
            "gfx.webrender.all" = true;
            "gfx.webrender.precache-shaders" = true;
            # "gfx.webrender.compositor.force-enabled" = true;
            "gfx.webrender.program-binary-disk" = true;
            "layout.css.devPixelsPerPx" = "1.25";
            "media.gpu-process-decoder" = true;
            "media.ffmpeg.vaapi.enabled" = true;
            "media.hardware-video-decoding.force-enabled" =
              lib.mkIf config.modules.gui.firefox.nvidiaHardwareDecoding true;
            "gfx.x11-egl.force-enabled" =
              lib.mkIf config.modules.gui.firefox.nvidiaHardwareDecoding true;
            "media.navigator.enabled" = false;
            "media.video_stats.enabled" = false;
            "mousewheel.acceleration.factor" = 0;
            "mousewheel.acceleration.start" = 0;
            "mousewheel.default.delta_multiplier_y" = 20;
            "network.IDN_show_punycode" = true;
            "network.allow-experiments" = false;
            "network.dns.disablePrefetch" = true;
            "network.prefetch-next" = false;
            # "permissions.default.shortcuts" = 2; # Don't steal my shortcuts!
            "privacy.donottrackheader.enabled" = true;
            "privacy.donottrackheader.value" = 1;
            # Teams renews its session through an embedded Microsoft sign-in page.
            # Dynamic partitioning supports an exception for that pair of origins.
            "privacy.restrict3rdpartystorage.skip_list" =
              "https://teams.cloud.microsoft,https://login.microsoftonline.com";
            "security.fileuri.strict_origin_policy" = false;
            "signon.rememberSignons" = false;
            "svg.context-properties.content.enabled" = true;
            "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
            "widget.content.gtk-theme-override" = config.theme.base16.name;
            "widget.content.allow-gtk-dark-theme" = true;
            "services.sync.prefs.sync.extensions.activeThemeID" = false;
          };
        };
      };
    };
  };
}
