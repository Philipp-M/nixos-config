{ buildFHSEnv, dpkg, libpcap, makeDesktopItem, requireFile, stdenvNoCC, lib }:
let
  realityscan-unwrapped = stdenvNoCC.mkDerivation {
    pname = "realityscan-unwrapped";
    version = "2.1.1.1";

    src = requireFile {
      name = "RealityScan-2.1.1.deb";
      sha256 = "sha256-2ClHuaPkQr1l5D/Y2kXDotp4ENAl2o30U+b3vZAoI3U=";
      message = ''
        Download the Linux installer from https://www.realityscan.com/linux,
        then add it to the Nix store with:

          nix-store --add-fixed sha256 RealityScan-2.1.1.deb
      '';
    };

    nativeBuildInputs = [ dpkg ];

    unpackPhase = ''
      dpkg-deb -x $src .
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -a opt usr $out/
      # Debian's postinst normally installs this configuration. Without it,
      # CrossOver loses its build metadata and bottle defaults.
      cp $out/opt/realityscan/share/crossover/data/realityscan.conf \
        $out/opt/realityscan/etc/realityscan.conf
      runHook postInstall
    '';

    dontFixup = true;
  };
in
buildFHSEnv {
  pname = "realityscan";
  version = realityscan-unwrapped.version;
  executableName = "realityscan-cli";
  runScript = "/opt/realityscan/bin/realityscan-cli";

  extraBuildCommands = ''
    mkdir -p $out/opt/realityscan
    # Debian uses a different SONAME for the same libpcap ABI.
    ln -s ${lib.getLib libpcap}/lib/libpcap.so.1 $out/usr/lib64/libpcap.so.0.8
  '';

  extraInstallCommands = ''
    ln -s realityscan-cli $out/bin/realityscan
    install -Dm644 ${makeDesktopItem {
      name = "realityscan";
      desktopName = "RealityScan";
      exec = "realityscan %F";
      icon = "realityscan";
      categories = [ "Graphics" "3DGraphics" ];
      startupWMClass = "realityscan.exe";
    }}/share/applications/realityscan.desktop $out/share/applications/realityscan.desktop
    install -Dm644 ${realityscan-unwrapped}/opt/realityscan/share/icons/256x256/crossover.png \
      $out/share/icons/hicolor/256x256/apps/realityscan.png
  '';

  extraBwrapArgs = [
    "--ro-bind"
    "${realityscan-unwrapped}/opt/realityscan"
    "/opt/realityscan"
  ];

  profile = ''
    export CX_ROOT=/opt/realityscan
    export GI_TYPELIB_PATH="/usr/lib/girepository-1.0''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
    export LD_LIBRARY_PATH="/run/opengl-driver/lib:/run/opengl-driver-32/lib:/usr/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  '';

  targetPkgs = pkgs: with pkgs; [
    alsa-lib
    atk
    cups
    dbus
    desktop-file-utils
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gobject-introspection
    gnutls
    gst_all_1.gst-plugins-base
    gst_all_1.gstreamer
    gtk3
    harfbuzz
    krb5
    liberation_ttf
    libgphoto2
    libglvnd
    libpcap
    libpulseaudio
    libunwind
    libusb1
    libxkbcommon
    ocl-icd
    openssl
    pango
    pcsclite
    perl
    (python3.withPackages (ps: [ ps.dbus-python ps.pycairo ps.pygobject3 ]))
    sensible-utils
    systemd
    vte
    vulkan-loader
    wayland
    xdg-utils
    libx11
    libxcomposite
    libxcursor
    libxext
    libxfixes
    libxi
  ];
}
