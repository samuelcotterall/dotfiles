This repository is a Nix-based dotfiles configuration for macOS using nix-darwin. The guidance below gives an AI coding agent the exact, repository-specific knowledge it needs to be productive quickly.

**Quick Facts**

- **Flake-based**: `flake.nix` is the entrypoint. Use flake-aware commands (e.g. `darwin-rebuild switch --flake`).
- **User config**: centralised in `home-manager/default.nix` — most edits to shell, packages, and user files belong here.
- **Git config**: managed in `home-manager/git.nix` using `programs.git`.
- **macOS system**: `darwin/darwin.nix` imports the home-manager config for system activation.
- **App configs**: stored in `.config/` and linked via `xdg.configFile`.

**High-level architecture / why things are structured this way**

- System vs user: `darwin/darwin.nix` imports the user-level Home Manager module (`home-manager/default.nix`). This keeps per-user configuration single-source-of-truth while system-level activation manages Homebrew, fonts, and macOS defaults.
- Declarative + imperative bits: most state is declarative (packages, files). For idempotent runtime maintenance (e.g., pipx upkeep, Docker completion updates) the repo uses small imperative helpers placed under `home.activation` to create wrappers and LaunchAgents — this avoids doing network or exec-heavy work inside interactive shell init.
- Config file linking: Application configs (like Ghostty) are stored in `.config/` and linked to `~/.config/` via `xdg.configFile`.

**Critical developer workflows (commands you will use)**

- Apply / activate changes (macOS / nix-darwin):
  - `darwin-rebuild switch --flake .#mbp`
- Update locked flakes:
  - `nix flake update` then commit `flake.lock`.
- Inspect generated runtime files (after activation):
  - `~/.zshrc` and `~/.zshenv` are generated from `home-manager/default.nix` — check them when debugging shell behavior.

**Project-specific conventions & patterns**

- Prefer adding runtime tools from `nixpkgs` in `home.packages`. Only use Homebrew for taps or packages requiring services integration.
- Avoid executing Nix store files directly from LaunchAgents — create small, writable wrapper scripts under `~/.local/bin` (pattern used for `pipx-updater-run`) so launchd can exec them.
- Shell init: keep heavy work out of `programs.zsh.initExtra`. Use lazy-init hooks (example: `_maybe_init_pyenv` attached to `chpwd`) and feature gates (`ZSH_FAST_STARTUP`) for fast interactive startup.
- Starship prompt: managed via `programs.starship` module, not manual eval in shell init.
- Git configuration: fully managed via `programs.git` in `home-manager/git.nix`.
- Completion/updater pattern: provide a managed stub file under `home.file` (e.g. `_docker` stub) and perform atomic updates at runtime only when the real CLI exists.

**Integration points & external dependencies**

- 1Password shell plugins (`programs._1password-shell-plugins`) — secrets are provided via the 1Password CLI. Avoid exposing secrets in the repo.
- LaunchAgents (macOS): checked in as `home.file."Library/LaunchAgents/..."` and bootstrapped in `home.activation` using `launchctl bootstrap`/`bootout` guarded by `-x` checks.
- pipx/pip packages: `~/.local/bin/pipx-updater` is placed as a store-managed script and invoked via a wrapper; logs go to `~/.local/.pipx-updater.log`.
- Homebrew: Only used for packages that require taps (`supabase`) or services (`postgresql`). Managed in `darwin/darwin.nix`.

**Where to look for concrete examples**

- `home-manager/default.nix` — primary file: packages, `home.file` entries, `programs.zsh.initExtra`, `home.activation` hooks, `programs.starship` config.
- `home-manager/git.nix` — git configuration using `programs.git`.
- `darwin/darwin.nix` — system-level config: Homebrew, fonts, macOS `system.defaults`.
- `flake.nix` — shows how the flake composes system and user configurations.
- `.config/ghostty/config` — example of app config linked via `xdg.configFile`.

**Actionable tasks for an AI coding agent**

- When adding a package, prefer `home.packages = with pkgs; [ ... ]` so hosts receive the binary from `nixpkgs`.
- When adding an app config, store it in `.config/<app>/` and link via `xdg.configFile."<app>/config".source = ../.config/<app>/config;`
- When changing shell init, update `home-manager/default.nix` and avoid adding network calls to `initExtra`; prefer `home.activation` for once-per-activation operations.
- If you add a LaunchAgent, mirror the existing pattern: add the plist under `home.file`, create a small wrapper in `~/.local/bin` via `home.activation`, and bootstrap with `launchctl` guarded by `-x` checks.
- For git changes, edit `home-manager/git.nix` using `programs.git` options.

**Package locations**

| Location                                      | Use case                            | Example                               |
| --------------------------------------------- | ----------------------------------- | ------------------------------------- |
| `home.packages` in `home-manager/default.nix` | Most CLI tools and dev dependencies | `nodejs_22`, `fzf`, `gh`              |
| `homebrew.brews` in `darwin/darwin.nix`       | Homebrew taps or services           | `supabase/tap/supabase`, `postgresql` |
| `homebrew.casks` in `darwin/darwin.nix`       | GUI applications                    | (none currently)                      |
