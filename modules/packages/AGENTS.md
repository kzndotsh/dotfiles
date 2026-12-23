# AGENTS.md — packages

> Scope: `modules/packages` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Flat `environment.systemPackages`. User systemd units are in `modules/services/`, not this file. **Desktop only** — hardened-vm has its own tiny list in `hosts/hardened-vm/configuration.nix`.

## Quick facts

- systemPackages list

## Formatters / linters

| Package | Scope |
|---------|-------|
| `nixfmt` | Nix (RFC-166 official formatter) |
| `ruff` | Python linter + formatter |
| `shellcheck` | shell script linter |
| `shfmt` | shell formatter |
| `taplo` | TOML formatter |
| `yamllint` | YAML linter |
| `markdownlint-cli2` | Markdown linter |
| `mdformat` | Markdown formatter (CommonMark) |
| `prettier` | JS / TS / JSON / CSS / HTML / MD |
| `typos` | source-code spell checker |

## Notable packages
**`wakatime-cli`** is installed (no desktop app in nixpkgs); API key goes in `~/.wakatime.cfg`.

Comms (**vesktop**, Element, Gajim, Signal, Telegram), **Kleopatra** (PGP GUI, shares the gpg keyring), media (**`czkawka-full`** — similar videos needs ffmpeg wrap), nix tools, **pandoc** + **typst**, **chromium** (Web Bluetooth), nixpkgs **`session-desktop`**, nixpkgs **`simplex-chat-desktop`**, **`tsukimi`** (GTK4 + mpv for Emby / Jellyfin). Webcam: **`v4l-utils`** (`v4l2-ctl`, `qv4l2`), **`cameractrls`** / GTK4 (nixpkgs carries the upstream Python 3.14 MIDI fix; the old src pin is gone), **`guvcview`**. **OBS** is `modules/programs/obs.nix`. **Spotify** is via Spicetify (`modules/programs/spicetify.nix`). **Profanity**, **btop-rocm**, and **micro** are `modules/wrappers/` (desktop). **Zathura** is `modules/desktop/xdg.nix` (PDF mime + `/etc/zathurarc`). **RuneLite** + **crankshaft** are `modules/gaming/`. **solaar** is `programs.solaar` + `hardware.logitech.wireless` (udev). Shell CLI (**eza**, **vivid**, **zoxide**, **mise**) is `modules/shell`. **Grok Bot** via flake `inputs.grok-bot` ([jordangarrison/grok-bot-flake](https://github.com/jordangarrison/grok-bot-flake)); `sand://` / `grokbot://` mime in `modules/desktop/xdg.nix`. **`claudeDesktop`** wraps `llm-agents` `claude-desktop` with `--password-store=gnome-libsecret`. **gitkraken** (unfree) is `modules/wrappers/gitkraken.nix`. Not installed: Cinny, Dino, Equibop, qTox, uTox.
## Tsukimi (Emby / Jellyfin)
- `pkgs.tsukimi` — desktop client; playback via **mpv** (`hwdec=auto-safe` in app settings)
- First run: add server URL, sign in; optional `~/.config/mpv/mpv.conf`
- Stale dirs safe to delete locally: `~/.local/share/jellyfin-desktop/`, `~/.config/jellyfin-desktop/`, `~/.cache/jellyfin-desktop/`

## User services
- `copyparty` / `cloudflared-files` — `modules/services/copyparty.nix` (`:3923`)
- `cloudflared-kiro` — `modules/ai/kiro-gateway.nix` (`:9000`, `kiro.kzn.sh`)

## Gotchas

- `wakatime-cli` CPU spikes (from `wakatime-cli --sync-ai-activity`, run by the claude-code-wakatime plugin) have two known causes, neither of them in Nix:
  1. A stuck offline queue: `~/.wakatime/offline_heartbeats.bdb` grows to tens of MB while syncs fail. Fix connectivity to `api.wakatime.com`, then delete the file.
  2. The AI-sync scan window is pinned to the oldest per-session cutoff in `~/.wakatime/wakatime-internal-ai-parsing.json`, so every run rereads all of `~/.kiro/sessions/cli` (GBs, since Kiro Crew makes many sessions). Fixed 2026-12-12 (96 s → 0.9 s per run): back the file up, then drop Kiro and OpenClaw session entries whose cutoff is more than 7 days old (jq on `.parsers.<name>.sessions`). Repeat if it creeps back. Upstream: wakatime/wakatime-cli#1691.

  Check which file a running sync is reading with `ls -l /proc/$(pgrep -x wakatime-cli)/fd`. Keep the plugin enabled; don't pin an older CLI.
- `inter` here does **not** register the font — that is `fonts.packages` in `modules/desktop/fonts.nix`.
- `claudeDesktop`: llm-agents' Linux build is a nixpkgs `buildFHSEnv`, whose `/etc` is a fixed list (no `gitconfig`; host `/etc` at `/.host-etc`). Claude Code sessions inside the app then run git without system config. The override adds `extraBwrapArgs` `--ro-bind-try /etc/gitconfig /etc/gitconfig` (same as the pending upstream PR; drop it once merged). Identity/signing also live in `~/.config/git` (see `modules/dev`).
- `claudeDesktop2` (`claude-desktop2`, menu entry "Claude (2)"): second account. `--user-data-dir=~/.config/Claude-2` gives it its own login and single-instance lock, so it runs beside the main app; `CLAUDE_CONFIG_DIR=~/.claude-2` matches the `claude2` alias in `modules/shell/zsh.nix`. `x-scheme-handler/claude` → `claude-url-handler` (set in `modules/desktop/xdg.nix`): sends `claude://` links (sign-in callback) to whichever profile is running (matches `--user-data-dir` in process cmdlines; `SingletonLock` pids are FHS-namespaced); both running → fuzzel picker; neither → profile 1.

- nixpkgs' `cargo-setup-hook.sh` (`cargoUseSystemLibs`) forces Rust builds onto system libs: `AWS_LC_SYS_USE_SYSTEM=1`, zstd/sqlite via pkg-config, and a nonexistent `JEMALLOC_OVERRIDE`. Apps that don't list those inputs fail in the `*-sys` build script. Add the lib to `buildInputs` (`withAwsLc` here; primp/chromadb in `modules/ai/open-webui.nix`) and drop the override once upstream catches up.

## Imported by
Desktop only.

## Related

- [`packages/AGENTS.md`](../../packages/AGENTS.md)
- [`modules/gaming/AGENTS.md`](../gaming/AGENTS.md)
- [`Root AGENTS.md`](../../AGENTS.md)
