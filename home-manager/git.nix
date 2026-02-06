{ ... }:

{
  programs.git = {
    enable = true;

    # User identity
    userName = "Samuel Cotterall";
    userEmail = "samuelcotterall@gmail.com";

    # Git LFS support
    lfs.enable = true;

    # Git settings
    extraConfig = {
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      # Prevent accidental pushes to upstream remotes; only origin should accept pushes.
      remote.upstream.pushurl = "no_push";
    };

    # Global ignore patterns
    ignores = [
      ".DS_Store"
      "*.swp"
      "*~"
      ".idea/"
      ".vscode/"
      "*.local"
    ];
  };
}
