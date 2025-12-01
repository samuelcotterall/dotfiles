This repository is a Nix-based dotfiles configuration for macOS (nix-darwin), NixOS, and general Linux. The guidance below gives an AI coding agent the exact, repository-specific knowledge it needs to be productive quickly.

**Quick Facts**

- **Flake-based**: `flake.nix` is the entrypoint. Use flake-aware commands (e.g. `home-manager switch --flake`, `darwin-rebuild switch --flake`).
- **User config**: centralised in `home-manager/default.nix` — most edits to shell, packages, and user files belong here.
- **macOS system**: `darwin/darwin.nix` imports the home-manager config for system activation.

**What changed recently (examples to inspect)**

- `home-manager/default.nix` contains zsh init (`programs.zsh.initExtra`), lazy pyenv logic, the `pipx-updater` stub and a LaunchAgent plist (`Library/LaunchAgents/org.user.pipx-updater.plist`). See the `home.file` and `home.activation` sections for patterns used to create wrapper scripts and bootstrapped agents.

**High-level architecture / why things are structured this way**

- System vs user: system flakes (`darwin/`, `nixos/`) import a single user-level Home Manager module so the same `home-manager/default.nix` is applied across hosts. This keeps per-user configuration single-source-of-truth and lets system-level activation manage system services while user activation sets up wrappers, launch agents, and user files.
- Declarative + imperative bits: most state is declarative (packages, files). For idempotent runtime maintenance (e.g., pipx upkeep, Docker completion updates) the repo uses small imperative helpers placed under `home.activation` to create wrappers and LaunchAgents — this avoids doing network or exec-heavy work inside interactive shell init.

**Critical developer workflows (commands you will use)**

- Apply / activate changes (macOS / nix-darwin):
  - `darwin-rebuild switch --flake .#<host>`
- Apply user-only changes (home-manager standalone):
  - `home-manager switch --flake .#samuelcotterall`
- Update locked flakes:
  - `nix flake update` then commit `flake.lock`.
- Inspect generated runtime files (after activation):
  - `~/.zshrc` and `~/.zshenv` are generated from `home-manager/default.nix` — check them when debugging shell behavior.

**Project-specific conventions & patterns**

- Prefer adding runtime tools from `nixpkgs` where possible (see recent change: `bun` added to `home.packages`). If an installer must be used, make it idempotent and run it from `home.activation` rather than `initExtra` to avoid slowing shells.
- Avoid executing Nix store files directly from LaunchAgents — create small, writable wrapper scripts under `~/.local/bin` (pattern used for `pipx-updater-run`) so launchd can exec them.
- Shell init: keep heavy work out of `programs.zsh.initExtra`. Use lazy-init hooks (example: `_maybe_init_pyenv` attached to `chpwd`) and feature gates (`ZSH_FAST_STARTUP`) for fast interactive startup.
- Completion/updater pattern: provide a managed stub file under `home.file` (e.g. `_docker` stub) and perform atomic updates at runtime only when the real CLI exists.

**Integration points & external dependencies**

- 1Password shell plugins (`programs._1password-shell-plugins`) — secrets are provided via the 1Password CLI. Avoid exposing secrets in the repo.
- LaunchAgents (macOS): checked in as `home.file."Library/LaunchAgents/..."` and bootstrapped in `home.activation` using `launchctl bootstrap`/`bootout` guarded by `-x` checks.
- pipx/pip packages: `~/.local/bin/pipx-updater` is placed as a store-managed script and invoked via a wrapper; logs go to `~/.local/.pipx-updater.log`.

**Where to look for concrete examples**

- `home-manager/default.nix` — primary file: packages, `home.file` entries, `programs.zsh.initExtra`, `home.activation` hooks.
- `darwin/darwin.nix` — host-level activation that imports `home-manager/default.nix`.
- `flake.nix` — shows how the flake composes system and user configurations.
- `README.md` — bootstrap and activation commands; use it to learn common workflows.

**Actionable tasks for an AI coding agent**

- When changing shell init, update `home-manager/default.nix` and avoid adding network calls to `initExtra`; prefer `home.activation` for once-per-activation operations.
- When adding a package prefer `home.packages = with pkgs; [ ... ]` so hosts receive the binary from `nixpkgs`.
- If you add a LaunchAgent, mirror the existing pattern: add the plist under `home.file`, create a small wrapper in `~/.local/bin` via `home.activation`, and bootstrap with `launchctl` guarded by `-x` checks.

If anything in these notes is unclear or you'd like me to add examples for a specific file or workflow (e.g., a step-by-step for adding a new LaunchAgent, or how to test zsh startup), tell me which area to expand and I will iterate.
