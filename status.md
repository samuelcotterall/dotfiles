**Project Status**

- **Progress:** Added `yt-dlp` to Home Manager (`home-manager/default.nix`). Enabled Dock process indicators in `darwin/darwin.nix`, applied via `darwin-rebuild`, and restarted the Dock.
- **Changes made:**
  - `home-manager/default.nix`: added `yt-dlp` to `home.packages`.
  - `darwin/darwin.nix`: set `system.defaults.dock.show-process-indicators = true` and applied the change.

**Recent Conversations / Actions**

- Added `yt-dlp` as a globally-available package (via Nix/Home Manager).
- Discussed reverting Dock/system settings; created a todo plan to find/restore an earlier commit and re-apply configuration if desired.
- Enabled Dock status indicators and applied the configuration with:

```bash
darwin-rebuild switch --flake .#mbp
killall Dock
```

- Notes: A `pipx` updater script and LaunchAgent exist in `home-manager/default.nix` for maintaining pipx-installed tools.

**Next Steps**

- **Find previous commit:** Run `git log -- darwin/darwin.nix` to locate the commit with the prior Dock/system settings.
- **Restore config file(s):** Use `git checkout <commit> -- darwin/darwin.nix` (and any other changed files), then commit the revert.
- **Apply configuration:** Run `darwin-rebuild switch --flake .#mbp` to apply the restored configuration.
- **Restart Dock / services:** Run `killall Dock` to immediately pick up Dock defaults; log out/in or reboot if deeper system defaults still need an activation step.
- **Verify:** Confirm the Dock and other system preferences match expectations; inspect `~/Library/Preferences` or run `defaults read` for troubleshooting.

**Quick file references**

- [`home-manager/default.nix`](home-manager/default.nix)
- [`darwin/darwin.nix`](darwin/darwin.nix)

If you want, I can (a) locate the exact commit with your previous Dock settings, (b) restore and commit the old files, and (c) apply the configuration for you.
