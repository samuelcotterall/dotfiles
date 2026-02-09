{ pkgs, ... }:

{
  # List packages installed in system profile. To search by name, run:
  # $ nix-env -qaP | grep wget
  environment.systemPackages =
    [
      pkgs.home-manager
    ];

  # Set up environment variables for Homebrew
  environment.variables = {
    HOMEBREW_PREFIX = "/opt/homebrew";
    HOMEBREW_CELLAR = "/opt/homebrew/Cellar";
    HOMEBREW_REPOSITORY = "/opt/homebrew";
    PATH = "/opt/homebrew/bin:/opt/homebrew/sbin:$PATH";
    MANPATH = "/opt/homebrew/share/man:$MANPATH";
    INFOPATH = "/opt/homebrew/share/info:$INFOPATH";
  };

  # Use files from the repository to manage system zsh configuration
  environment.etc = {
    "zshrc" = { source = ./etc/zshrc; };
    "zprofile" = { source = ./etc/zprofile; };
  };

  # Use a custom configuration.nix location.
  # $ darwin-rebuild switch -I darwin-config=$HOME/.config/nixpkgs/darwin/configuration.nix
  environment.darwinConfig = "$HOME/dotfiles/darwin";

  # Auto upgrade nix package and the daemon service.
  nix.enable = false;

  # nix.gc.automatic = true;
  # nix.gc.options = "--delete-older-than 30d";

  # Create /etc/zshrc that loads the nix-darwin environment.
  programs = {
    gnupg.agent.enable = true;
    zsh.enable = true;
  };

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 4;

  fonts.packages = [
    pkgs.jetbrains-mono
  ];

  services = {};

  homebrew = {
    enable = true;
    # Only keep packages that benefit from Homebrew (taps, services, etc.)
    # pnpm and semgrep are now managed via home.packages in home-manager
    brews = [
      "supabase/tap/supabase"  # Requires tap
      "postgresql"             # Services integration
    ];
    casks = [];
    # Clean up unmanaged Homebrew packages on activation
    onActivation.cleanup = "zap";
  };

  system = {
    # macOS system defaults - declaratively manage system preferences
    defaults = {
      dock = {
        autohide = true;
        orientation = "bottom";
        show-process-indicators = true;
        show-recents = false;
        static-only = true;
      };
      # finder = {
      #   AppleShowAllExtensions = true;
      #   FXDefaultSearchScope = "SCcf";  # Search current folder by default
      #   FXEnableExtensionChangeWarning = false;
      #   ShowPathbar = true;
      # };
      # NSGlobalDomain = {
      #   AppleKeyboardUIMode = 3;  # Full keyboard access for all controls
      #   "com.apple.keyboard.fnState" = true;  # Use F1, F2, etc. as standard function keys
      #   NSAutomaticWindowAnimationsEnabled = false;
      #   NSWindowShouldDragOnGesture = true;  # Drag windows from any part
      # };
    };
    # keyboard = {
    #   enableKeyMapping = true;
    #   remapCapsLockToControl = true;
    # };
  };
}
