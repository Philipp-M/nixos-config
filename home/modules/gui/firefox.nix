{ ... }:
{ pkgs, lib, config, ... }: {
  options.modules.gui.firefox.enable = lib.mkEnableOption "Enable personal firefox config";
  options.modules.gui.firefox.nvidiaHardwareDecoding = lib.mkEnableOption
    "NVIDIA VA-API decoding (disables Firefox's RDD sandbox)";

  config = lib.mkIf config.modules.gui.firefox.enable {
    programs.firefox = {
      enable = true;
      # NVIDIA's VA-API bridge needs access blocked by the decoder sandbox.
      # Intel/AMD use native VA-API and keep the sandbox enabled.
      package = lib.mkIf config.modules.gui.firefox.nvidiaHardwareDecoding (
        pkgs.firefox.overrideAttrs (old: {
          makeWrapperArgs = (old.makeWrapperArgs or [ ]) ++ [
            "--set" "MOZ_DISABLE_RDD_SANDBOX" "1"
            "--set" "LIBVA_DRIVER_NAME" "nvidia"
            "--set" "NVD_BACKEND" "direct"
          ];
        })
      );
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
          isDefault = true;
          userChrome = ''
            /* Don't hide my booksmark bar in fullscreen! */
            #PersonalToolbar {
                visibility: unset !important;
            }
          '';
          settings = {
            "beacon.enabled" = false;
            "browser.safebrowsing.appRepURL" = "";
            "browser.send_pings" = false;
            "browser.startup.page" = 3;
            "browser.fullscreen.autohide" = false;
            "browser.tabs.closeWindowWithLastTab" = true;
            "browser.tabs.tabMinWidth" = 30;
            "browser.urlbar.speculativeConnect.enabled" = false;
            "devtools.theme" = "${config.theme.base16.kind}";
            "dom.battery.enabled" = false;
            "dom.event.clipboardevents.enabled" = true;
            "dom.webgpu.enabled" = true;
            "extensions.pocket.enabled" = false;
            "general.smoothScroll" = false;
            "geo.enabled" = false;
            "gfx.webrender.all" = true;
            "gfx.webrender.precache-shaders" = true;
            "gfx.webrender.compositor" = true;
            # "gfx.webrender.compositor.force-enabled" = true;
            "gfx.webrender.program-binary-disk" = true;
            "layout.css.devPixelsPerPx" = "1.25";
            "media.gpu-process-decoder" = true;
            "media.ffmpeg.vaapi.enabled" = true;
            "media.rdd-ffmpeg.enabled" = true;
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
            "network.http.referer.XOriginPolicy" = 2;
            "network.http.referer.XOriginTrimmingPolicy" = 2;
            "network.http.referer.trimmingPolicy" = 1;
            "network.prefetch-next" = false;
            # "permissions.default.shortcuts" = 2; # Don't steal my shortcuts!
            "privacy.donottrackheader.enabled" = true;
            "privacy.donottrackheader.value" = 1;
            # Teams renews its session through an embedded Microsoft sign-in page.
            # Dynamic partitioning supports an exception for that pair of origins.
            "privacy.firstparty.isolate" = false;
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
