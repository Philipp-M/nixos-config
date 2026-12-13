# This module enables all personal X.org desktop environment related stuff for home-manager
{ ... }:
{ pkgs, lib, config, ... }:
{
  options.modules.gui.enable = lib.mkEnableOption "Enable all personal gui configurations";

  config = lib.mkIf config.modules.gui.enable {
    modules.gui = {
      alacritty.enable = true;
      blender.enable = true;
      kitty.enable = true;
      autorandr.enable = true;
      desktop-environment.enable = true;
      firefox.enable = true;
      mpv.enable = true;
      zed-editor.enable = true;
    };

    # too small for dedicated module
    programs.obs-studio = {
      enable = true;
      plugins = [ pkgs.obs-studio-plugins.wlrobs pkgs.obs-studio-plugins.obs-pipewire-audio-capture pkgs.obs-studio-plugins.droidcam-obs ];
    };
    programs.zathura = {
      enable = true;
      options = {
        page-cache-size = 50;
        page-thumbnail-size = 16777216;
      };
    };
  };
}
