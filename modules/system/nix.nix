{ inputs, ... }:
{
  flake.modules.nixos.nix = { pkgs, config, ... }: {
    nixpkgs.config = import ./_nixpkgs-config.nix;
    nixpkgs.overlays = [ (import ./_deduplicate.nix) ];

    environment.systemPackages = with pkgs; [
      nix-du
      nix-tree
      nix-query-tree-viewer
      inputs.comma.packages.${pkgs.stdenv.hostPlatform.system}.default
      nixpkgs-review
    ];

    nix = {
      package = pkgs.nixVersions.latest;
      registry.nixpkgs.flake = inputs.nixpkgs;
      nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];

      settings = {
        auto-optimise-store = true;
        keep-failed = true;
        trusted-users = [ "root" "@wheel" ];
        substituters = [ "https://nix-cache.mildenberger.me" "https://cache.nixos.org/" ];
        trusted-public-keys = [
          "nix-cache.mildenberger.me:dcNVw3YMUReIGC5JsMN4Ifv9xjbQn7rkDF7gJIO0ZoI="
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        ];
        extra-substituters = [ "https://cache.numtide.com" ];
        extra-trusted-public-keys = [
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        ];
        experimental-features = [ "nix-command" "flakes" "ca-derivations" ];
      };
    };

    systemd.user.services."sync-nix-cache" = {
      path = [ config.programs.ssh.package ];
      enable = true;
      script = "${config.nix.package}/bin/nix copy -s --to ssh://nix-cache.mildenberger.me /run/current-system";
      startAt = "hourly";
    };
  };
}
