{
  flake.modules.nixos.git = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      git
      gh
      git-crypt
      git-secret
      gti
      gitui
      diff-so-fancy
    ];
  };

  flake.modules.homeManager.git = { pkgs, lib, ... }: {
    programs.gitui.enable = true;
    programs.difftastic = {
      enable = true;
      git = {
        enable = true;
        mode = "external";
      };
      options = {
        background = "light";
        sort-paths = true;
      };
    };
    programs.git = {
      enable = true;
      settings = {
        user = {
          name = "Philipp Mildenberger";
          email = "philipp@mildenberger.me";
        };
        init.defaultBranch = "main";
        safe.directory = "*";
        pull.rebase = true;
        rebase.autostash = true;
        rerere.enabled = true;
        submodule.recurse = true;
        alias = {
          pushall = "!git remote | xargs -L1 git push --all";
          c = "commit -v";
          diffd = "!git -c diff.external= diff --no-ext-diff";
          difff = "!git -c diff.external= -c core.pager='${lib.getExe pkgs.diff-so-fancy} | less --tabs=4 -RFX' diff --no-ext-diff";
        };
      };
      lfs.enable = true;
    };
  };
}
