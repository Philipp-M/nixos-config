{
  inputs = {
    nixpkgs.url = "github:Philipp-M/nixpkgs/personal-staging";
    # nixpkgs.url = "git+file:///home/philm/dev/personal/nix/nixpkgs";
    flake-compat = { url = "github:edolstra/flake-compat"; flake = false; };
    flake-parts = { url = "github:hercules-ci/flake-parts"; inputs.nixpkgs-lib.follows = "nixpkgs"; };
    flake-utils = { url = "github:numtide/flake-utils"; inputs.systems.follows = "systems"; };
    systems.url = "github:nix-systems/default";
    nix-index-database = { url = "github:Mic92/nix-index-database"; inputs.nixpkgs.follows = "nixpkgs"; };
    deploy-rs = { url = "github:serokell/deploy-rs"; inputs.nixpkgs.follows = "nixpkgs"; inputs.flake-compat.follows = "flake-compat"; inputs.utils.follows = "flake-utils"; };
    impermanence = { url = "github:nix-community/impermanence"; inputs.nixpkgs.follows = "nixpkgs"; inputs.home-manager.follows = "home-manager"; };
    zen-browser = { url = "github:0xc000022070/zen-browser-flake"; inputs.home-manager.follows = "home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    helix = { url = "github:Philipp-M/helix/personal-staging-slop"; inputs = { nixpkgs.follows = "nixpkgs"; rust-overlay.follows = "rust-overlay"; }; };
    nix-snapd = { url = "github:nix-community/nix-snapd"; inputs = { nixpkgs.follows = "nixpkgs"; flake-compat.follows = "flake-compat"; flake-parts.follows = "flake-parts"; }; };
    rust-overlay = { url = "github:oxalica/rust-overlay"; inputs.nixpkgs.follows = "nixpkgs"; };
    musnix = { url = "github:musnix/musnix"; inputs.nixpkgs.follows = "nixpkgs"; };
    agenix = { url = "github:ryantm/agenix"; inputs.nixpkgs.follows = "nixpkgs"; };
    rycee-nur-expressions = { url = "git+https://gitlab.com/rycee/nur-expressions.git"; flake = false; };
    rycee-firefox-addons = { url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons"; inputs.nixpkgs.follows = "nixpkgs"; };
    comma = { url = "github:nix-community/comma"; inputs = { nixpkgs.follows = "nixpkgs"; flake-compat.follows = "flake-compat"; utils.follows = "flake-utils"; }; };
    home-manager = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    # home-manager = { url = "git+file:///home/philm/dev/personal/desktop-environment/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    # kanata = { url = "github:jtroo/kanata"; flake = false; };
    niri = { url = "github:epireyn/niri-flake"; inputs = { nixpkgs.follows = "nixpkgs"; }; };
    mpv-ai-upscale = { url = "github:Alexkral/AviSynthAiUpscale"; flake = false; };
    mpv-default-shader-pack = { url = "github:iwalton3/default-shader-pack"; flake = false; };
    fzf-fish = { url = "github:PatrickF1/fzf.fish"; flake = false; };
    llm-agents.url = "github:numtide/llm-agents.nix";
    whisrs = { url = "github:y0sif/whisrs"; inputs = { nixpkgs.follows = "nixpkgs"; flake-utils.follows = "flake-utils"; }; };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } ({ lib, moduleLocation, ... }: {
      config.systems = [ "x86_64-linux" ];

      # flake-parts' modules option omits keys. Give each export a stable identity
      # so importing a group and one of its members evaluates the member only once.
      options.flake.modules = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.deferredModule);
        apply = lib.mapAttrs (class: lib.mapAttrs (name: module:
          { ... }: {
            _class = class;
            key = "${toString moduleLocation}#modules.${class}.${name}";
            imports = [ module ];
          }));
      };

      # Underscore-prefixed helpers are imported by their owning topic.
      imports = builtins.filter
        (path: lib.hasSuffix ".nix" path && !lib.hasPrefix "_" (baseNameOf path))
        (lib.filesystem.listFilesRecursive ./modules);
    });
}
