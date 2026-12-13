# NixOS and Home Manager

[Hosts](modules/hosts) share [system defaults](modules/system/default.nix). The flake output for WS02 is `office`.

Home Manager exports [`modules.homeManager.cli`](modules/cli/default.nix) for headless machines and [`modules.homeManager.gui`](modules/gui/default.nix) for desktops. Individual modules such as `fish` and `helix` use this flake’s pinned inputs.
