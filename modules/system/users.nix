{
  flake.modules.nixos.users = {
    # Members of wheel can run sudo without a password.
    security.polkit.enable = true;
    security.sudo.enable = true;
    security.sudo.wheelNeedsPassword = false;

    users.users.philm = {
      uid = 1000;
      isNormalUser = true;
      extraGroups = [
        "input"
        "uinput"
        "audio"
        "dialout"
        "networkmanager"
        "systemd-journal"
        "adbusers"
        "realtime"
        "video"
        "power"
        "wheel" # Enable ‘sudo’ for the user.
        "docker"
      ];
    };
    users.extraGroups.vboxusers.members = [ "philm" ];
  };
}
