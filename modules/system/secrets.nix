{ inputs, ... }:
{
  flake.modules.nixos.secrets = {
    imports = [
      inputs.agenix.nixosModules.age
      ../../secrets/nix-expressions/nixos.nix
    ];

    home-manager.users.philm.imports = [
      (import ../../secrets/nix-expressions/firefox.nix inputs)
    ];
  };

  flake.modules.nixos.personal-login = { config, ... }: {
    age.secrets.philm-password.file = ../../secrets/philm-password;

    users.mutableUsers = false;
    users.users.philm.hashedPasswordFile = config.age.secrets.philm-password.path;
    users.users.root.hashedPasswordFile = config.age.secrets.philm-password.path;
  };
}
