{ inputs, config, lib, ... }:
let
  inherit (config.flake.modules.homeManager) theme;

  useNvidia = osConfig: osConfig.hardware.nvidia.enabled && osConfig.hardware.nvidia.videoAcceleration;

  sharedSettings = config: osConfig: {
    # Load the locally built S3 Console add-on at startup.
    "xpinstall.signatures.required" = false;
    "extensions.autoDisableScopes" = 0;
    "devtools.theme" = config.theme.base16.kind;
    "general.smoothScroll" = false;
    "gfx.webrender.all" = true;
    "media.gpu-process-decoder" = true;
    "media.ffmpeg.vaapi.enabled" = true;
    "mousewheel.acceleration.factor" = 0;
    "mousewheel.acceleration.start" = 0;
    "mousewheel.default.delta_multiplier_y" = 20;
    "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
  } // lib.optionalAttrs (useNvidia osConfig) {
    "media.hardware-video-decoding.force-enabled" = true;
    "gfx.x11-egl.force-enabled" = true;
  };

  # NVIDIA's VA-API bridge needs access blocked by the decoder sandbox.
  decoderEnv = osConfig: lib.optionalAttrs (useNvidia osConfig) {
    MOZ_DISABLE_RDD_SANDBOX = "1";
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
  };

  addonId = "s3-console@local";

  manifest = builtins.toJSON {
    manifest_version = 3;
    name = "S3 Console";
    version = "1.0";
    browser_specific_settings.gecko.id = addonId;
    omnibox.keyword = "s3";
    background.scripts = [ "background.js" ];
  };

  background = ''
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

  s3ConsoleAddon = pkgs: pkgs.runCommand "firefox-s3-console" {
    nativeBuildInputs = [ pkgs.zip ];
    passthru.addonId = addonId;
  } ''
    extensions="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
    mkdir -p "$extensions"
    zip -j "$extensions/${addonId}.xpi" \
      ${pkgs.writeTextDir "manifest.json" manifest}/manifest.json \
      ${pkgs.writeTextDir "background.js" background}/background.js
  '';
in
{
  flake.modules.homeManager.firefox = { pkgs, config, osConfig, ... }: {
    imports = [ theme ];

    programs.firefox = {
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
        ] ++ lib.concatLists (lib.mapAttrsToList (name: value: [ "--set" name value ]) (decoderEnv osConfig));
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

      profiles.default = {
        # Developer Edition selects this name in profiles.ini.
        name = "dev-edition-default";
        path = "default";
        isDefault = true;
        extensions.packages = [ (s3ConsoleAddon pkgs) ];
        userChrome = ''
          /* Don't hide my booksmark bar in fullscreen! */
          #PersonalToolbar {
              visibility: unset !important;
          }
        '';
        settings = sharedSettings config osConfig // {
          "browser.safebrowsing.appRepURL" = "";
          "browser.startup.page" = 3;
          "browser.fullscreen.autohide" = false;
          "browser.tabs.tabMinWidth" = 30;
          "browser.urlbar.speculativeConnect.enabled" = false;
          "dom.battery.enabled" = false;
          "dom.webgpu.enabled" = true;
          "extensions.pocket.enabled" = false;
          "geo.enabled" = false;
          "gfx.webrender.precache-shaders" = true;
          # "gfx.webrender.compositor.force-enabled" = true;
          "gfx.webrender.program-binary-disk" = true;
          "layout.css.devPixelsPerPx" = "1.25";
          "media.navigator.enabled" = false;
          "media.video_stats.enabled" = false;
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
          "widget.content.gtk-theme-override" = config.theme.base16.name;
          "widget.content.allow-gtk-dark-theme" = true;
          "services.sync.prefs.sync.extensions.activeThemeID" = false;
        };
      };
    };
  };

  flake.modules.homeManager.zen-browser = { config, osConfig, ... }: {
    imports = [ inputs.zen-browser.homeModules.default ];

    programs.zen-browser = {
      enable = true;
      env = decoderEnv osConfig;
      profiles.default = {
        extensions.packages = config.programs.firefox.profiles.default.extensions.packages;
        settings = sharedSettings config osConfig // {
          "zen.theme.content-element-separation" = 0;
          "ui.systemUsesDarkTheme" = if config.theme.base16.kind == "dark" then 1 else 0;
        };
        userChrome = with config.theme.base16.colors; ''
          :root {
            --zen-primary-color: #${base0D.hex.rgb} !important;
            --zen-main-browser-background: #${base00.hex.rgb} !important;
            --toolbar-bgcolor: #${base00.hex.rgb} !important;
            --toolbar-color: #${base05.hex.rgb} !important;
            --toolbar-field-background-color: #${base01.hex.rgb} !important;
            --toolbar-field-color: #${base05.hex.rgb} !important;
          }
        '';
      };
    };
  };
}
