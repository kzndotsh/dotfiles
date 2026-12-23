# AGENTS.md — desktop

> Scope: `modules/desktop` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

WM-agnostic desktop: greeter, theme, fonts, audio, XDG/session, keyring, gnupg bootstrap, workstation sudo.

## Files

| File | Role |
|------|------|
| `default.nix` | Barrel: audio, greetd, theme, fonts, xdg, keyring, gnupg, security, a11y |
| `greetd.nix` | regreet in cage, wallpaper from `assets/wallpaper.png`, `GDK_SCALE=2` |
| `theme.nix` | GTK3/4 (Tokyonight-Dark derivation), Kvantum, Qt, cursor |
| `fonts.nix` | `fonts.packages` + fontconfig rasterizer + `defaultFonts` |
| `xdg.nix` | mime defaults, zathura + `/etc/zathurarc`, session env (1Password agent, ghostty, mise, npm/pnpm/bun/python PATH + prefixes), `SSL_CERT_FILE` + `/etc/ssl/cert.pem` symlink |
| `keyring.nix` | gnome-keyring + greetd PAM (`enableGnomeKeyring`) |
| `gnupg.nix` | `gnupg-xdg-bootstrap` (`config.my.home` / `username`) + `programs.gnupg.agent` with `pinentry-gnome3` (can save passphrases in gnome-keyring) |
| `a11y.nix` | `services.gnome.at-spi2-core` on. Off means nixpkgs exports `NO_AT_BRIDGE=1` + `GTK_A11Y=none` and no assistive tool can read apps. Orca was tried and removed (Sway can't give it global keys) |
| `security.nix` | `wheelNeedsPassword = mkDefault false`, `@users` memlock infinity |

## Assets

| File | Role |
|------|------|
| `assets/wallpaper.png` | Regreet (`greetd.nix`) + Sway `output … background` (copied to `/etc/sway/wallpaper.png`). swaylock uses `screenshots` + effects, not the image |

Replace wallpaper → rebuild desktop. No EXIF GPS in commits.

## Sway

All WM config in `desktop/sway/` — import that directory from the host separately.

## TLS certs (`xdg.nix`)

mise/uv standalone Python (python-build-standalone) ships its own OpenSSL, which looks for `/etc/ssl/cert.pem`. NixOS has no such file, so HTTPS fails with certificate errors. `xdg.nix` sets `SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt` and links `/etc/ssl/cert.pem` to the same bundle. The env var needs a re-login; the symlink works after switch.

## Hardened-VM

Imports **`theme.nix` + `fonts.nix` only** — not this barrel. XFCE theme extras are inline in the VM host.

## Fonts (`fonts.nix`)

Family strings are load-bearing. Rename `Inter Nerd Font` / `JetBrainsMono Nerd Font Mono` in GTK, Sway, greetd, Firefox, Ghostty, fuzzel, and XFCE together.

- greetd also sets `font.package = pkgs.inter-nerdfont` — cage does not inherit this list automatically.
- `inter` in `modules/packages/default.nix` does **not** register the font. Only `fonts.packages` does.
- `serif` is Inter (sans) on purpose — matches Firefox. `Noto Serif` is the real serif fallback.
- Wine Xft (`wine/default.nix`) must stay aligned with hintslight / rgb / lcddefault. `fonts.fontDir.enable` is off; `/run/current-system/sw/share/X11/fonts` does not exist.
- `cache32Bit` is off. 32-bit Wine may miss the fontconfig cache.
- Do not add `noto-fonts-color-emoji` next to Twitter Color Emoji.

```bash
fc-match sans
fc-match serif
fc-match mono
fc-match emoji
fc-list : family | grep -E 'Inter Nerd Font$|JetBrainsMono Nerd Font Mono$|Twitter Color Emoji'
```

Expect: Inter Nerd Font / Inter Nerd Font / JetBrainsMono Nerd Font Mono / Twitter Color Emoji.

## Mime defaults (`xdg.nix`)

| Type | Handler |
|------|---------|
| PDF | zathura (`org.pwmt.zathura.desktop`; nixpkgs with-plugins / mupdf) |
| audio/* + extra video | mpv |
| `text/plain`, `application/x-shellscript` | micro |
| `discord:` | vesktop |
| `sgnl:` / `signalcaptcha:` | Signal |
| `tonsite:` | Telegram |
| `cursor:` | `cursor-url-handler.desktop` |
| `sand:` / `grokbot:` | Grok Bot (`grok-bot.desktop`; flake `inputs.grok-bot`) |
| http(s) / HTML | Firefox |
| `xmpp:` | Gajim |
| archives | File Roller |
| directories | Nautilus |
| images | swayimg |

Zathura: `pkgs.zathura` here (not `modules/packages`). Tokyo Night + recolor in `/etc/zathurarc`. No NixOS `programs.zathura`.

`xdg.terminal-exec` → Ghostty (`com.mitchellh.ghostty.desktop`). Needed so Nautilus can launch `Terminal=true` apps (micro, btop). `TERMINAL=ghostty` is not enough.

## Gotchas

- Privacy (`theme.nix` dconf): GTK recent files and thumbnails are off on purpose, so Nautilus shows plain icons. Clipboard history is wiped at login in `sway/autostart.nix`.
- greetd does not substack `login` PAM — keyring unlock is `pam.services.greetd`, not `login`.
- Sway also execs `gnome-keyring-daemon --components=secrets`.
- GPG passphrase popup: `pinentry-mode loopback` in `$GNUPGHOME/gpg.conf` bypasses it. After changing the pinentry, run `gpgconf --kill gpg-agent`. SSH stays on 1Password, so keep `enableSSHSupport` off.
- `SSH_AUTH_SOCK` / `TERMINAL=ghostty` / bash `HISTFILE` live here so they do not leak onto the VM. Zsh history is `programs.zsh.histFile` in `modules/shell`.
- **Global JS/Python (mise)**: `sessionVariables` here set mise shims, npm/pnpm/bun/python bin PATH, `UV_PYTHON_DOWNLOADS=never`, and related prefixes. Tool pins and scripting libs live in [`../dev/mise.nix`](../dev/mise.nix). After pin changes: `systemctl --user restart mise-global-tools`.

## Related

- [`modules/desktop/sway/AGENTS.md`](sway/AGENTS.md)
- [`modules/hardening/AGENTS.md`](../hardening/AGENTS.md) — `baseline.nix` + `ssh.nix`
- [`Root AGENTS.md`](../../AGENTS.md)
