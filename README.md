# Dotfiles

This repository contains my Nix-based dotfiles for setting up a reproducible development environment on macOS using Nix Flakes, home-manager, and nix-darwin.

## Structure

- `flake.nix` / `flake.lock`: Flake entrypoint and dependency lock file.
- `devenv.nix` / `devenv.yaml`: Optional development shell configuration.
- `darwin/`: macOS-specific system configuration (`darwin.nix`).
- `home-manager/`: User-level configuration, imported by Darwin setup.
  - `default.nix`: Main user config (packages, shell, files).
  - `git.nix`: Git configuration.
- `.config/`: Application configuration files (Ghostty, etc.).
- `docs/`: Project documentation and reviews.

## Key Features

- Declarative package management for user and system.
- Home-manager for user environment (shell, aliases, packages, etc).
- macOS support via nix-darwin with system defaults management.
- Secure secrets and plugin management with 1Password shell plugins.
- Starship prompt configuration.
- Ghostty terminal configuration.

## Install Nix

**macOS:** [Determinate Systems Installer](https://github.com/DeterminateSystems/nix-installer)

```sh
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

## Bootstrap

> [!WARNING]
> Review and adapt configuration as needed before running.

### macOS (Darwin)

```sh
# Clone the repository
git clone https://github.com/samuelcotterall/dotfiles.git ~/dotfiles
cd ~/dotfiles

# Build and activate
nix run nix-darwin -- switch --flake .#mbp
```

## Update

### Darwin

```sh
# Apply configuration changes
darwin-rebuild switch --flake .#mbp

# Update flake inputs (nixpkgs, home-manager, etc.)
nix flake update
darwin-rebuild switch --flake .#mbp
```

## How it fits together

```
flake.nix
    └── darwin/darwin.nix (system config)
            └── home-manager/default.nix (user config)
                    └── home-manager/git.nix
```

- **System-level config** (`darwin/darwin.nix`) manages Homebrew, fonts, macOS defaults, and imports home-manager.
- **User-level config** (`home-manager/default.nix`) sets up your shell, environment variables, aliases, and packages.
- **Secrets/plugins**: 1Password shell plugins are enabled for secure secrets and CLI integration.

## Adding Packages

### Via Nix (preferred)

Add to `home.packages` in `home-manager/default.nix`:

```nix
home.packages = with pkgs; [
  # ... existing packages ...
  your-new-package
];
```

### Via Homebrew (for taps or services)

Add to `homebrew.brews` or `homebrew.casks` in `darwin/darwin.nix`:

```nix
homebrew = {
  brews = [
    "supabase/tap/supabase"  # Requires tap
  ];
  casks = [
    "some-gui-app"
  ];
};
```

## Configuration Files

Application configs are stored in `.config/` and linked via `xdg.configFile`:

- **Ghostty**: `.config/ghostty/config` → `~/.config/ghostty/config`
- **Starship**: Managed via `programs.starship` in home-manager

## Customization

- Edit `home-manager/default.nix` to add or remove packages, shell aliases, or environment variables.
- Edit `home-manager/git.nix` to modify git settings.
- Edit `darwin/darwin.nix` for system-level changes (Homebrew, macOS defaults, fonts).

## Security Notes

- Git pushes to `upstream` are blocked via `remote.upstream.pushurl = no_push`; use `origin` for pushes.
- `gh` runs through the 1Password plugin alias, so `GITHUB_TOKEN` is fetched on demand instead of being exported globally.

---

For more details, see the [Home Manager manual](https://nix-community.github.io/home-manager/) and [nix-darwin manual](https://daiderd.com/nix-darwin/).
