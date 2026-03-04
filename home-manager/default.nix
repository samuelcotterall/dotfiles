{ pkgs, config, lib, inputs, ... }:

{
  imports = [
    ./git.nix
    inputs._1password-shell-plugins.hmModules.default
  ];

  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [
    (final: prev:
      if prev ? "_1password-cli"
      then { _1password = prev."_1password-cli"; }
      else { })
  ];

  home = {

    username = "samuelcotterall";
    homeDirectory = "/Users/samuelcotterall";
    stateVersion = "24.05"; # Please read the comment before changing.

    packages = with pkgs; [
      # Shell enhancements
      zsh-history-substring-search
      zsh-autosuggestions
      zsh-syntax-highlighting
      zsh-you-should-use
      fzf
      zoxide
      direnv

      # Development tools
      nodejs_22
      bun
      yarn
      pnpm
      python3
      pyenv
      pipx
      rustup

      # Build tools
      cmake
      mkcert

      # Security & code quality
      gitleaks
      pre-commit

      # CLI tools
      gh
      _1password-cli
      yt-dlp
    ];
  };

  # Link Ghostty terminal configuration
  xdg.configFile."ghostty/config".source = ../.config/ghostty/config;

  # Provide a managed fallback docker completion so new shells always have
  # something to source even if the Docker CLI isn't available at activation.
  # The runtime updater in `programs.zsh.initExtra` will replace this stub
  # atomically when a real `docker completion zsh` is available.
  home.file = {
    ".local/share/zsh/site-functions/_docker".text = ''
    # Home Manager managed stub for docker completion
    # If the real Docker CLI is available the runtime updater will replace this
    # file with the full completion script; this stub gives a minimal useful
    # fallback to avoid missing completion errors.
    _docker() {
      compadd build run compose ps images pull push exec logs start stop rm rmi
    }
    compdef _docker docker
    '';
    ".zshenv".text = ''
    # Prepend the user site-functions directory to fpath early so compinit can
    # autoload completions managed by Home Manager (e.g. _docker). This runs for
    # all zsh shells before other init files.
      fpath=("$HOME/.local/share/zsh/site-functions" $fpath)
      # Ensure user-local bin is in PATH early so user-installed npm global
      # packages (prefix ~/.local) are found before system/nix paths.
      export PATH="$HOME/.local/bin:$PATH"
      # pnpm global binaries location (`pnpm i -g`)
      export PNPM_HOME="$HOME/.local/share/pnpm"
      export PATH="$PNPM_HOME:$PATH"
        # Bun installation prefix and path
        export BUN_INSTALL="$HOME/.bun"
        export PATH="$BUN_INSTALL/bin:$PATH"
    '';
    ".npmrc".text = ''
      # Use a user-local npm prefix so `npm install -g` writes to ~/.local and
      # doesn't try to modify the read-only Nix store.
      prefix = ~/.local
    '';
    # LaunchAgent plist to run the pipx updater once per day.
    "Library/LaunchAgents/org.user.pipx-updater.plist".text = ''
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple Computer//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>Label</key>
        <string>org.user.pipx-updater</string>
        <key>ProgramArguments</key>
        <array>
          <string>${config.home.homeDirectory}/.local/bin/pipx-updater</string>
        </array>
        <key>StartInterval</key>
        <integer>86400</integer>
        <key>StandardOutPath</key>
        <string>${config.home.homeDirectory}/.local/.pipx-updater.log</string>
        <key>StandardErrorPath</key>
        <string>${config.home.homeDirectory}/.local/.pipx-updater.log</string>
      </dict>
      </plist>
    '';
  };

  # Ensure the LaunchAgent is available on activation.
  home.activation = {
    pipxLaunchAgent = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p "${config.home.homeDirectory}/.local/bin" "${config.home.homeDirectory}/Library/LaunchAgents"
      # Keep a launchd-executable updater script outside the Nix store.
      cat > "${config.home.homeDirectory}/.local/bin/pipx-updater" <<'PIPXUPDATER'
#!/usr/bin/env sh
set -eu

UPDATER_LOG="$HOME/.local/.pipx-updater.log"
PIPX_BIN="${pkgs.pipx}/bin/pipx"

if [ ! -x "$PIPX_BIN" ]; then
  PIPX_BIN="$(command -v pipx 2>/dev/null || true)"
fi

if [ -z "$PIPX_BIN" ]; then
  echo "pipx not found, skipping updater" >>"$UPDATER_LOG" 2>&1 || true
  exit 0
fi

{
  "$PIPX_BIN" ensurepath || true
  "$PIPX_BIN" install --force uv || "$PIPX_BIN" upgrade uv || true
} >>"$UPDATER_LOG" 2>&1
PIPXUPDATER
      /bin/chmod 755 "${config.home.homeDirectory}/.local/bin/pipx-updater" || true

      # Bootstrap once; avoid bootout/bootstrap on every activation.
      if [ -x /bin/launchctl ] || [ -x /usr/bin/launchctl ]; then
        LAUNCHCTL=/bin/launchctl
        [ -x /usr/bin/launchctl ] && LAUNCHCTL=/usr/bin/launchctl
        if ! "$LAUNCHCTL" print "gui/$(id -u)/org.user.pipx-updater" >/dev/null 2>&1; then
          "$LAUNCHCTL" bootstrap "gui/$(id -u)" "${config.home.homeDirectory}/Library/LaunchAgents/org.user.pipx-updater.plist" || true
        fi
      fi
    '';
    # Initialize rustup toolchain for user via activation (idempotent)
    rustupToolchain = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      # Ensure ~/.local/bin and ~/.cargo/bin exist
      mkdir -p "${config.home.homeDirectory}/.local/bin" "${config.home.homeDirectory}/.cargo/bin"

      # Prefer the Nix-provided rustup binary, fallback to any in PATH
      if [ -x "${pkgs.rustup}/bin/rustup" ]; then
        RUSTUP="${pkgs.rustup}/bin/rustup"
      else
        RUSTUP="$(command -v rustup 2>/dev/null || true)"
      fi

      # If rustup isn't available, skip (rustup is provided via home.packages so this is unlikely)
      if [ -z "$RUSTUP" ]; then
        echo "rustup not found, skipping rustup activation" >/dev/stderr || true
        exit 0
      fi

      # If no active toolchain is configured, try to set up the stable toolchain non-interactively
      if ! "$RUSTUP" show active-toolchain >/dev/null 2>&1; then
        # Use rustup to install and set the default stable toolchain
        "$RUSTUP" toolchain install stable --no-self-update --allow-downgrade >>"${config.home.homeDirectory}/.rustup-activation.log" 2>&1 || true
        "$RUSTUP" default stable >>"${config.home.homeDirectory}/.rustup-activation.log" 2>&1 || true
      else
        # Update existing toolchain
        "$RUSTUP" update >>"${config.home.homeDirectory}/.rustup-activation.log" 2>&1 || true
      fi

      # Create shims in ~/.local/bin so tools are on PATH early (zshenv already prepends ~/.local/bin)
      for exe in rustc cargo rustfmt clippy; do
        if [ -x "${config.home.homeDirectory}/.cargo/bin/$exe" ]; then
          ln -sf "${config.home.homeDirectory}/.cargo/bin/$exe" "${config.home.homeDirectory}/.local/bin/$exe" || true
        fi
      done
    '';
    # bun is provided via nixpkgs (added to `home.packages`) so no runtime installer
  };

  programs._1password-shell-plugins = {
    enable = true;
    plugins = with pkgs; [ gh ];
  };

  programs.home-manager.enable = true;

  # Starship prompt - cross-shell prompt with sensible defaults
  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      character = {
        success_symbol = "[➜](bold green)";
        error_symbol = "[➜](bold red)";
      };
      directory = {
        truncation_length = 3;
        truncate_to_repo = true;
      };
      git_branch = {
        symbol = " ";
      };
      nodejs = {
        symbol = " ";
      };
      python = {
        symbol = " ";
      };
      nix_shell = {
        symbol = " ";
      };
    };
  };

  programs.zsh = {
    enable = true;
    sessionVariables = {
      OP_PLUGIN_ALIASES_SOURCED = 1;
      PATH = "/opt/homebrew/bin:/opt/homebrew/sbin:$PATH";
    };

    shellAliases = {
      gh = "op plugin run -- gh";
      h2 = "$(npm prefix -s)/node_modules/.bin/shopify hydrogen";
      ".." = "cd ..";
      "..." = "cd ../..";
      "...." = "cd ../../..";
    };
    initExtra = ''
        setopt completealiases
        # Note: Starship prompt is initialized via programs.starship.enableZshIntegration

        # Add Homebrew to PATH
        export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"

        # fzf keybindings and completion
        [ -f ${pkgs.fzf}/share/fzf/key-bindings.zsh ] && source ${pkgs.fzf}/share/fzf/key-bindings.zsh
        [ -f ${pkgs.fzf}/share/fzf/completion.zsh ] && source ${pkgs.fzf}/share/fzf/completion.zsh

        # zsh-autosuggestions (provide inline suggestions from history)
        source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh

        # zsh-history-substring-search (up/down to search history by substring)
        source ${pkgs.zsh-history-substring-search}/share/zsh-history-substring-search/zsh-history-substring-search.zsh
        bindkey '^[[A' history-substring-search-up
        bindkey '^[[B' history-substring-search-down

        # you-should-use (suggest aliases when typing full commands)
        source ${pkgs.zsh-you-should-use}/share/zsh/plugins/you-should-use/you-should-use.plugin.zsh

        # zoxide (fast directory jumping)
        if [ -x "${pkgs.zoxide}/bin/zoxide" ]; then
          eval "$(${pkgs.zoxide}/bin/zoxide init zsh)"
        fi

  # pyenv lazy-init area
  # Lazy initialize pyenv only when entering Python projects to speed up shell startup.
  export PYENV_ROOT="$HOME/.pyenv"

        # _pyenv_activate_once: perform one-time initialization of pyenv in this shell
        _pyenv_activate_once() {
          # avoid reinitializing
          [ -n "$${PYENV_ACTIVE-}" ] && return
          # add pyenv bin to PATH and init
          export PATH="$PYENV_ROOT/bin:$PATH"
          if command -v pyenv 1>/dev/null 2>&1; then
            eval "$(pyenv init -)"
            pyenv rehash 2>/dev/null || true
            export PYENV_ACTIVE=1
          fi
        }



        # _maybe_init_pyenv: check for Python project files and initialize lazily
        _maybe_init_pyenv() {
          # If already active, nothing to do
          [ -n "$${PYENV_ACTIVE-}" ] && return
          # Check for common Python project markers in the current directory
          if [ -f .python-version ] || [ -f pyproject.toml ] || [ -f Pipfile ] || [ -d .venv ]; then
            _pyenv_activate_once
          fi
        }

        # Ensure add-zsh-hook is available and attach _maybe_init_pyenv to chpwd so
        # it runs whenever you change directories.
        autoload -Uz add-zsh-hook 2>/dev/null || true
        if type add-zsh-hook >/dev/null 2>&1; then
          add-zsh-hook chpwd _maybe_init_pyenv
        fi

        # Run once for the current working directory at shell startup (non-blocking)
        _maybe_init_pyenv



          # direnv (project env management)
          if [ -x "${pkgs.direnv}/bin/direnv" ]; then
            eval "$( ${pkgs.direnv}/bin/direnv hook zsh )"
          fi
        # --- migrated from /etc/zshrc.local ---
        # Enable UTF-8 combining characters support when appropriate
        if [[ ! -x /usr/bin/locale ]] || [[ "$(locale LC_CTYPE)" == "UTF-8" ]]; then
          setopt COMBINING_CHARS
        fi

        # Disable the log builtin to avoid conflict with /usr/bin/log
        disable log || true

        # History behaviour
        export HISTFILE="${config.home.homeDirectory}/.zsh_history"
        SAVEHIST=1000
        HISTSIZE=2000
        setopt HIST_IGNORE_DUPS SHARE_HISTORY HIST_FCNTL_LOCK

        # Beep on error
        setopt BEEP || true

        # Default key bindings and prompt
        bindkey -e || true
        # Prefer starship for prompt if installed; only set PS1 fallback when
        # starship isn't available so we don't override a user-installed prompt.
        if command -v starship >/dev/null 2>&1; then
          : # starship already initialized above with `eval "$(starship init zsh)"`
        else
          PS1="%n@%m %1~ %# "
        fi

        # Terminal-specific system support (if present)
        [ -r "/etc/zshrc_$TERM_PROGRAM" ] && . "/etc/zshrc_$TERM_PROGRAM"
        # --- end migration ---


        # pipx updater moved to a LaunchAgent: ~/Library/LaunchAgents/org.user.pipx-updater.plist
        # This avoids spawning background jobs from interactive shells.


        # Docker CLI zsh completion: ensure site-functions dir is in fpath
        ZSH_SITE_FUNCS="$HOME/.local/share/zsh/site-functions"
        mkdir -p "$ZSH_SITE_FUNCS"
        fpath=("$ZSH_SITE_FUNCS" $fpath)


  # Safe updater: if the real `docker` CLI is available, generate a
        # temporary completion file and atomically replace the managed file
        # only when different. This avoids slowing every shell startup and
        # keeps the activation-time managed stub as the authoritative source.
  if command -v docker >/dev/null 2>&1; then
          # If the completion file is a symlink (managed by home-manager/Nix),
          # don't try to overwrite it from shell startup — that can trigger an
          # interactive "override" prompt. Only update when the target is a
          # regular file owned/writable by the user.
          if [ -L "$ZSH_SITE_FUNCS/_docker" ]; then
            : # skip updater for home-managed symlink
          else
            TMPFILE="$ZSH_SITE_FUNCS/_docker.tmp"
            if docker completion zsh > "$TMPFILE" 2>/dev/null; then
              if [ ! -f "$ZSH_SITE_FUNCS/_docker" ] || ! cmp -s "$TMPFILE" "$ZSH_SITE_FUNCS/_docker"; then
                mv -f "$TMPFILE" "$ZSH_SITE_FUNCS/_docker"
              else
                rm -f "$TMPFILE"
              fi
            fi
          fi
  fi


  # Optionally skip expensive completion init and highlighting for fast startup tests
        if [ -z "$${ZSH_FAST_STARTUP-}" ]; then
          # Ensure completion system is initialized so new completions are picked up
          autoload -Uz compinit
          compinit -u

          # zsh-syntax-highlighting should be sourced last
          source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
        else
          # Fast startup: skip compinit and syntax highlighting
          :
        fi
    '';
  };

}
