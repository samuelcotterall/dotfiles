# Dotfiles Project Review

> Review conducted: 1 February 2026
> **Status: Issues Resolved**
>
> Note: This is a point-in-time review. Current repository state may differ from details below.

## Executive Summary

This Nix-based dotfiles repository has been reviewed and updated. All identified issues have been addressed, including git configuration, documentation accuracy, package organization, and configuration management.

---

## Changes Made

### 1. Git Remote Configuration ✅

- Added `remote.upstream.pushurl = no_push` to prevent accidental pushes to upstream
- Pushes now only go to `origin` (your fork)

### 2. Removed Broken NixOS Configuration ✅

- Deleted `nixos/` directory which had invalid flake-incompatible imports

### 3. Cleaned Up Project Structure ✅

- Removed empty `.config/zsh/` directory
- Removed duplicate entries from `.gitignore`
- Deleted `.config/git/.gitconfig` (now fully managed by home-manager)

### 4. Migrated Git Config to Home-Manager ✅

Updated `home-manager/git.nix` to fully manage git configuration:

- User name and email
- Default branch (`main`)
- LFS support
- Global ignore patterns
- Pull/push/fetch settings

### 5. Added Starship Configuration ✅

Added `programs.starship` module with:

- Zsh integration enabled
- Custom character symbols
- Directory truncation settings
- Nerd font icons for git, nodejs, python, nix

### 6. Linked Ghostty Configuration ✅

Added `xdg.configFile` to link `.config/ghostty/config` to `~/.config/ghostty/config`

### 7. Organized home.packages ✅

Reorganized with clear comment sections:

- Shell enhancements
- Development tools
- Build tools
- Security & code quality
- CLI tools

Also fixed:

- Removed redundant `pkgs.` prefix
- Fixed inconsistent indentation

### 8. Moved Packages from Homebrew to Nix ✅

Moved to `home.packages`:

- `pnpm`
- `semgrep`

Kept in Homebrew (require taps/services):

- `supabase/tap/supabase`
- `postgresql`

### 9. Enabled macOS System Defaults ✅

Uncommented and configured `system.defaults` in `darwin.nix`:

- Dock: autohide, left orientation, no recents
- Finder: show extensions, path bar, search current folder
- Keyboard: caps lock → control, full keyboard access

### 10. Updated Documentation ✅

**README.md:**

- Removed references to NixOS/WSL (not supported)
- Fixed bootstrap commands
- Added "Adding Packages" section
- Added "Configuration Files" section
- Documented structure accurately

**copilot-instructions.md:**

- Removed dated "recent change" references
- Added package location table
- Updated to reflect current architecture

---

## Current Project Structure

```
dotfiles/
├── .github/
│   ├── copilot-instructions.md    ✅ Updated
│   └── workflows/
│       └── security-scan.yml      ✅ Kept
├── .config/
│   └── ghostty/config             ✅ Linked via xdg.configFile
├── darwin/
│   └── darwin.nix                 ✅ Updated (system.defaults enabled)
├── home-manager/
│   ├── default.nix                ✅ Updated (packages, starship, ghostty)
│   └── git.nix                    ✅ Updated (full git config)
├── docs/
│   └── REVIEW.md                  ✅ This file
├── flake.nix                      ✅ Unchanged
├── flake.lock                     ✅ Unchanged
├── README.md                      ✅ Updated
├── .gitignore                     ✅ Cleaned up
└── devenv.nix/yaml                ✅ Unchanged
```

---

## Package Inventory (Updated)

### Nix (home.packages)

**Shell enhancements:** `zsh-history-substring-search`, `zsh-autosuggestions`, `zsh-syntax-highlighting`, `fzf`, `zoxide`, `direnv`

**Development tools:** `nodejs_22`, `bun`, `yarn`, `pnpm`, `python3`, `pyenv`, `pipx`

**Build tools:** `cmake`, `mkcert`

**Security & code quality:** `gitleaks`, `pre-commit`, `semgrep`

**CLI tools:** `gh`, `_1password-cli`

### Nix (system - darwin.nix)

`home-manager`, `rust-bin.stable.latest.default`, `jetbrains-mono` (font)

### Homebrew (darwin.nix)

`supabase/tap/supabase`, `postgresql`

### Programs managed via home-manager modules

- `programs.starship` - prompt
- `programs.git` - version control
- `programs.zsh` - shell
- `programs._1password-shell-plugins` - secrets

---

## Applying Changes

To apply all changes:

```sh
darwin-rebuild switch --flake .#mbp
```

Note: The first activation after these changes may require:

1. Homebrew to uninstall `pnpm` and `semgrep` (handled by `onActivation.cleanup = "zap"`)
2. A terminal restart for Starship prompt changes

---

## External Tools (Not Managed)

These tools are installed on your system but intentionally not managed by this dotfiles repo:

| Tool                | Reason                              |
| ------------------- | ----------------------------------- |
| VS Code settings    | Synced externally via Settings Sync |
| Zed editor          | Not currently in use                |
| `stripe` CLI        | Manually installed via Homebrew     |
| `subfinder`         | Manually installed via Homebrew     |
| npm global packages | Managed independently               |

---

## Security Notes

### Good Practices ✅

- 1Password shell plugins for secrets
- `GITHUB_TOKEN` uses `op://` reference, not plaintext
- Gitleaks and Semgrep scanning in CI
- Pre-commit hooks for secret detection
- Git upstream configured to prevent accidental pushes
- `GITHUB_TOKEN` is no longer exported globally; the `gh` alias pulls it on demand via 1Password

### Recommendations

- Consider adding a `.secrets.baseline` file for detect-secrets
- The git user email is public (standard for open-source work)
