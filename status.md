**Project Status**

- **Progress:** Reviewed Dock behavior regression and identified prior `static-only = true` as the root cause of non-persistent Dock items.
- **Changes made:**
  - `darwin/darwin.nix`: explicitly set `system.defaults.dock.static-only = false` so manually added Dock items persist.

**Recent Conversations / Actions**

- Added `yt-dlp` as a globally-available package (via Nix/Home Manager).
- Investigated Dock persistence regression and traced it to an earlier `system.defaults.dock.static-only = true` setting.
- To apply the Dock persistence fix:

```bash
darwin-rebuild switch --flake .#mbp
killall Dock
```

- Notes: A `pipx` updater script and LaunchAgent exist in `home-manager/default.nix` for maintaining pipx-installed tools.

**Next Steps**

- **Apply configuration:** Run `darwin-rebuild switch --flake .#mbp`.
- **Restart Dock:** Run `killall Dock` so the updated `static-only` value takes effect immediately.
- **Verify:** Add an app to the Dock and confirm it remains after Dock restarts.

**Quick file references**

- [`home-manager/default.nix`](home-manager/default.nix)
- [`darwin/darwin.nix`](darwin/darwin.nix)

If you want, I can (a) locate the exact commit with your previous Dock settings, (b) restore and commit the old files, and (c) apply the configuration for you.
