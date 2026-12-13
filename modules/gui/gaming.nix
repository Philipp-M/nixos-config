{
  flake.modules.nixos.games = { pkgs, ... }: {
    programs.steam = {
      enable = true;
      gamescopeSession.enable = true;
    };

    environment.systemPackages = with pkgs; [
      ryubing
      winetricks
      protontricks
      unityhub
      steam-run
    ];
  };
}
