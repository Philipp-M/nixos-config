{
  flake.modules.nixos.networking = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      kubo
      openvpn
    ];

    networking.useDHCP = false;
    # debugging of local webservices from external devices like smartphones
    networking.firewall.allowedTCPPorts = [ 80 443 8080 8081 8000 8001 3000 6600 7201 ];
    networking.firewall.allowedUDPPorts = [ 80 443 8080 8081 8000 8001 3000 6600 7201 ];
    networking.firewall.allowedTCPPortRanges = [{ from = 1714; to = 1764; }];
    networking.firewall.allowedUDPPortRanges = [{ from = 1714; to = 1764; }];

    # Enable the OpenSSH daemon.
    services.openssh = {
      enable = true;
      settings.PermitRootLogin = "yes";
      settings.X11Forwarding = true;
    };
    services.vnstat.enable = true;
  };
}
