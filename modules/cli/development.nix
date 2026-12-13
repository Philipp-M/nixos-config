{ inputs, config, ... }:
{
  # Standalone Home Manager users need the same toolchain without a system overlay.
  flake.lib.rustToolchain = pkgs:
    (inputs.rust-overlay.lib.mkRustBin { } pkgs).selectLatestNightlyWith
      (toolchain: toolchain.default.override {
        extensions = [ "rustfmt" "rust-analyzer" "rust-src" "miri" ];
        targets = [ "x86_64-unknown-linux-gnu" "wasm32-unknown-unknown" "x86_64-pc-windows-gnu" "aarch64-linux-android" ];
      });

  flake.modules.nixos.development = { lib, pkgs, ... }: {
    nixpkgs.overlays = [ inputs.rust-overlay.overlays.default ];

    networking.hosts."127.0.0.1" = [ "work" "www" "spa-test" ];
    # nginx is sandboxed and doesn't allow reading from /home
    systemd.services.nginx.serviceConfig = {
      ProtectSystem = lib.mkForce false;
      ProtectHome = lib.mkForce false;
    };
    services.nginx = {
      user = "philm"; # because all content is served locally in home for testing
      enable = true;
      recommendedGzipSettings = true;
      virtualHosts = {
        "work" = {
          root = "/home/philm/dev/work/";
          locations."/".extraConfig = "autoindex on;";
        };
        "www" = {
          default = true;
          root = "/home/philm/dev/personal/www/";
          locations."/".extraConfig = "autoindex on;";
        };
        "spa-test" = {
          # simple test for SPAs, that need to use / with normal history routing
          root = "/home/philm/dev/personal/www/spa-test";
          locations."/".extraConfig = ''
            try_files $uri $uri/ /index.html;
            autoindex on;
          '';
        };
      };
    };

    environment.systemPackages = with pkgs; [
      # Build and debug
      cmake
      earthbuild
      flatpak-builder
      gcc
      gdb
      gnumake
      lldb
      llvmPackages.bintools
      meson
      mold
      patchelf
      perf
      pkg-config
      valgrind
      wild

      # Languages and tooling
      beamPackages.elixir
      dart
      ghc
      jdk
      php
      poetry
      python3
      python3Packages.pip
      python3Packages.setuptools
      ruby
      tree-sitter
      zig

      # Source code
      kakoune
      mercurial
      pijul
      tokei

      # Data and APIs
      gnuplot
      graphql-client
      grpc-client-cli
      openapi-generator-cli
      sqlite
      websocat

      # Android and Vulkan
      android-tools
      glslang
      vulkan-tools
      vulkan-headers
      vulkan-loader
      vulkan-validation-layers

      # Rust
      (config.flake.lib.rustToolchain pkgs)
      cargo-expand
      cargo-update
      cargo-insta
      cargo-make
      cargo-flamegraph
      cargo-watch
      cargo-leptos
      cargo-llvm-lines

      # WebAssembly
      binaryen
      trunk
      twiggy
      wasm-bindgen-cli
      wasm-pack

      # Web
      yarn
      deno
      nodejs_24
      pnpm
      biome
      miniserve
    ] ++ (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      codex
      claude-code
      opencode
    ]);
  };
}
