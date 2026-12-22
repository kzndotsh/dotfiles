# AGENTS.md — desktop/sway

> Scope: `modules/desktop/sway` — inherits [`AGENTS.md`](../../../AGENTS.md) unless noted.

Sway Wayland session — config, bar, lock, notifications, launcher.

## Files

| File | Role |
|------|------|
| `default.nix` | `programs.sway`, portals, xdpw buffer patch. `initial_session` is commented out (no auto-login). |
| `config.nix` | `/etc/sway/config` — vars, look, DP-3; imports fragments |
| `keybinds.nix` | `/etc/sway/config.d/10-keybinds.conf` |
| `windows.nix` | `/etc/sway/config.d/20-windows.conf` — `for_window` / `no_focus` |
| `autostart.nix` | `/etc/sway/config.d/30-autostart.conf` |
| `waybar.nix` | Tokyo Night CSS + JSONC; `custom/gpu` script reads amdgpu sysfs (`card*`/`hwmon*`) |
| `swaylock.nix` | swaylock-effects (not stock swaylock) |
| `swaync.nix` | notification center + RuneLite focus-on-notify |
| `swayr.nix` | fuzzel window switcher + `swayrd` |
| `nightlight.nix` | `wl-gammarelay-rs` user unit + `nightlight` CLI (color temperature / brightness over D-Bus); drives Waybar `custom/nightlight` + `custom/brightness` |
| `safeeyes.nix` + `safeeyes.json` | Safe Eyes enforced breaks (20 s / 20 min, 15 min / 2 h, strict, swaylock after long break; paused while mic/camera in use) |

## User config symlinks

Each module pins `~/.config/<app>` → `/etc/...` so XDG does not shadow NixOS (`man 1 sway` searches `~/.config` before `/etc`). Same pattern in `waybar.nix`, `swaylock.nix`, `swaync.nix`, `swayr.nix`.

## Gotchas

- **Mod** is `Mod1` (Alt).
- **Includes are explicit** (not `config.d/*`): `nixos.conf` first, then `10-keybinds`, `20-windows`, `30-autostart`. man 5: the same include is loaded only once; a glob would still list `nixos.conf` plus our files. NixOS writes `nixos.conf` (`sway-session.target`).
- **`programs.sway.extraPackages`** is overridden: `pulseaudio` (`pactl`), `swayidle`, `swaylock-effects`. Default would also install `foot`, `wmenu`, `brightnessctl`, stock `swaylock`.
- Autotiling: `exec` not `exec_always`.
- **XEmbed tray** (Java AWT `SystemTray`, Wine, e.g. SimpleX): waybar only hosts SNI, so `autostart.nix` runs the patched `xembedsniproxy` from [`packages/xembedsniproxy`](../../../packages/xembedsniproxy/AGENTS.md) (gray AWT background removed, Id = WM_CLASS). Do not add a waybar `tray.icons` override for these; the live icon comes through. AWT checks for a tray once at startup, so restart the app if the proxy came up later. SimpleX also needs Settings → Appearance → close behavior **Minimize to tray**.
- Volume/mic binds use `pactl` + `--locked` (work on lock screen). Waybar mixer click is `pwvucontrol`. No brightness binds (desktop).
- GTK icons: `gsettings` must stay **TokyoNight-SE** (`theme.nix`). Papirus is for fuzzel/swayr only.
- `exec_always xrdb -load /etc/X11/Xresources` — Wine Xft (`modules/wine`).
- XWayland click offset: `xrandr --output XWAYLAND* --primary` (needs `pos 0 0`; hotplug drops primary).
- `$mod+Shift+s` runs unmanaged `~/.local/bin/zipline-upload`.
- **Dropdown terminal:** `$mod+Shift+Return` calls the running single-instance Ghostty's `toggle-quick-terminal` D-Bus action with `gdbus` (look set in `modules/wrappers/ghostty.nix`). Ghostty `global:` keybinds don't work on Sway, so Sway owns the key. Don't bind `ghostty +toggle-quick-terminal`: the wrapper prefixes `--config-file=…`, so the `+action` isn't the first argument and Ghostty ignores it. `quick-terminal-autohide` stays off because on Sway the dropdown loses focus on open and autohide hid it at once. The running instance keeps the config file it started with, and closing every window doesn't quit it once the quick terminal has been opened. Apply config changes with `pkill -x ghostty` (this also closes every Ghostty terminal).
- **swayidle `-w`:** lock with `swaylock -f` or DPMS never fires. `inhibit_idle focus` on RuneLite/DAWs skips lock while focused. **`wl-video-idle-inhibit`** (`packages/wl-video-idle-inhibit/`) skips lock while any `/dev/video*` is open.
- **Tearing:** output `allow_tearing yes` + `max_render_time off` + `for_window` on `steam_app_*` / `gamescope`. Fullscreen only.
- Stock `config.in` binds we skip: `$mod+r` resize mode, scratchpad `$mod+minus`, brightnessctl, `$mod+Shift+c` reload (we use `$mod+Shift+r`).
- **Zoom Workplace**: `as_toolbar` + title `^Zoom Workplace$` float; `^Zoom Workplace - Licensed account$` tiled. Older `app_id="zoom"` / `class="zoom"` stay.
- **AIRI Tamagotchi**: float + sticky + border none for `app_id` airi / `ai.moeru.airi`, `class=AIRI`, and `title="(?i)^AIRI$"`. In-app pin is flaky on Wayland; Sway sticky is the real always-visible. Launch: the untracked `~/.local/bin/airi` launcher, not a Nix-installed command. Build the FHS wrapper by hand first: `nix build -f ~/dotfiles/packages/airi/fhs.nix -o ~/.local/opt/airi/fhs-result` (see [`packages/airi/AGENTS.md`](../../../packages/airi/AGENTS.md)).
- **RuneLite** (XWayland): `no_focus` + float for `title=win` (runelite#19076). `inhibit_idle focus`. Request Focus → Force does not work on Sway. swaync `scripts.runelite-focus` runs `swaymsg … focus` on `notify-send`. Manual: `$mod+Ctrl+grave`. Wrapper: `modules/gaming/runelite.nix`.
- swaync: `/etc/xdg/swaync/` (symlinked). Reload: `swaync-client --reload-config`. systemd unit is **not** `wantedBy` graphical-session — D-Bus activation via waybar.
- **Screencast freeze** (stuck frame in Meet/Zoom/Vesktop): patch `XDPW_PWR_BUFFERS` 2→4 (emersion/xdg-desktop-portal-wlr#395; #396 not merged). ExecStart is the patched binary + `--loglevel=WARN`. Stock xdpw stays in extraPortals for `.portal` files. On freeze: `journalctl --user -u xdg-desktop-portal-wlr -n 50`. Do **not** set PipeWire `link.max-buffers` (already 16).
- **Safe Eyes**: `safeeyes.json` is copied with tmpfiles `C` (Safe Eyes rewrites it), so it is never overwritten. After editing it here: `rm ~/.config/safeeyes/safeeyes.json`, rebuild (or `sudo systemd-tmpfiles --create`), `systemctl --user restart safeeyes`. Own `systemd.user.services.safeeyes` (not `services.safeeyes`): flake pkgs is read-only, so the package override (croniter + `pw-play`/`swayidle` on the wrapper PATH for Health Stats / Audible Alert / Smart Pause) can't reach the upstream module. The override also copies icons + `.desktop` from site-packages into `share/` (nixpkgs doesn't): the tray item sends a bare icon name, so without them Waybar shows a blank slot. A switch doesn't restart running user units: `systemctl --user daemon-reload && systemctl --user restart safeeyes`. No `for_window` rule: the break screen (`app_id` `io.github.slgobinath.SafeEyes`) fullscreens itself per output.
- **Safe Eyes call pause**: user unit `safeeyes-call-pause` polls every 10 s and runs `safeeyes --disable` while a PipeWire `Stream/Input/Audio` node is `running` (peak meters and sink-monitor capture excluded) or `safeeyes-cam-busy` finds a `/dev/video*` that is streaming (`VIDIOC_REQBUFS` count=0 → `EBUSY`); `--enable` when both go idle. Not "fd open" like `wl-video-idle-inhibit`: Firefox keeps the webcam open with no stream, which paused breaks forever. Disable resets the break timer. Browsers often keep the mic stream running while muted. A second reader of the OBS virtual cam (`/dev/video10`, v4l2loopback) isn't seen as busy; the mic check covers calls. Logs: `journalctl --user -u safeeyes-call-pause`.
- **Night light**: starts neutral (6500K, 100%) every session and never warms on a schedule. Keep it manual. Brightness floors at 30% in `nightlight dimmer` so a stray scroll can't black out the screen. Waybar has no shift+scroll, so brightness is its own module. `wl-gammarelay-rs watch` starts its own relay if none is on the bus, so a stopped unit still "works" until Waybar restarts. Unit: `systemctl --user status wl-gammarelay`.
- `WLR_SCENE_DISABLE_DIRECT_SCANOUT=1` — AMD/RADV fullscreen artifacts (swaywm/sway#8498).
- Portal `Inhibit=none` — Sway `inhibit_idle` owns idle so it does not fight swayidle.

## Docs

- [sway(5)](https://man.archlinux.org/man/sway.5) / [sway-output(5)](https://man.archlinux.org/man/sway-output.5)
- [config.in](https://github.com/swaywm/sway/blob/master/config.in) — upstream sample
- [Arch wiki: Sway](https://wiki.archlinux.org/title/Sway)
- [sway-config-fedora](https://gitlab.com/fedora/sigs/sway/sway-config-fedora) — `config.d` split reference

## Related

- [`modules/gaming/AGENTS.md`](../../gaming/AGENTS.md)
- [`modules/wrappers/AGENTS.md`](../../wrappers/AGENTS.md) — fuzzel, ghostty
- [`modules/desktop/AGENTS.md`](../AGENTS.md)
- [`Root AGENTS.md`](../../../AGENTS.md)
