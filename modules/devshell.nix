{ inputs, config, ... }:
{
  perSystem = { pkgs, system, ... }: {
    devShells.default = with pkgs;
      let nixBin = writeShellScriptBin "nix" "${nixVersions.stable}/bin/nix --option experimental-features 'nix-command flakes' \"$@\""; in
      mkShell {
        buildInputs = [
          alsa-lib # Link the voice-control regression tests.
          f2fs-tools
          gptfdisk
          git
          nix-zsh-completions
          git-crypt
          inputs.agenix.packages.${system}.default
          inputs.deploy-rs.packages."${system}".default
          nixos-install-tools
          nixBin
          (nixos { nix.package = nixVersions.stable; }).nixos-rebuild
        ];
        shellHook = "export FLAKE=\"$(pwd)\"";
      };
  };

  # Preserve the flake-compat shell.nix entry point.
  flake.devShell.x86_64-linux = config.flake.devShells.x86_64-linux.default;
}
