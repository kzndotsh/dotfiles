# `kaizen@ikigai ~/dotfiles ❄`

![Desktop demo](assets/demo.png)

My personal NixOS flake: [Sway](https://swaywm.org/) desktop, hardened libvirt VM, Hetzner VPS. System modules only; no Home Manager. [Tokyo Night](https://github.com/folke/tokyonight.nvim) on the desktop stack.

> [!IMPORTANT]
> These dotfiles are built for my hardware, domain, workflows, and secrets. **Not a template**; they will not work out of the box on your machine. Do not `nh os switch` or `nixos-rebuild switch` this flake on foreign hardware. If you fork, start with [`lib/identity.nix`](lib/identity.nix), your own `hardware-configuration.nix`, and your own age keys and files in `secrets/`; see [AGENTS.md](AGENTS.md) for the rest.

## Hosts

| | Flake attr | Note |
|--|------------|------|
| Desktop | `ikigai` | Ryzen 5800X, RX 6700 XT; daily driver |
| Guest | `hardened-vm` | libvirt qcow2; throwaway sessions, leaves nothing behind |
| Guest | `windows-vm` | libvirt qcow2; tuned Windows 11, no GPU passthrough currently. Domain XML lives in the desktop config; the flake attr is only a topology stub |
| Server | `vps` | Hetzner cx33; public services on kzn.sh |

## Hardware

What `ikigai` actually runs on.

| | |
|--|--|
| Board | ASRock B550AM Gaming |
| CPU | AMD Ryzen 7 5800X — Zen 3, 8C/16T, up to 4.85 GHz |
| GPU | AMD Radeon RX 6700 XT — Navi 22 / RDNA 2, 12 GB, `gfx1031` |
| Memory | 128 GB, no disk swap (zram, zstd, 50%) |
| Display | MSI MAG 275UD E14 — 27" 4K @ 144 Hz, DP-3 at scale 2× |
| Boot / root | Samsung 970 EVO Plus 2 TB NVMe — LUKS ext4 root + EFI |
| Storage | WD SN550 1 TB NVMe, Samsung 870 QVO 2 TB SATA, 14 TB HDD (LUKS, `/mnt/crypt`) |
| Network | Intel I211 gigabit (`enp5s0`), Intel AC 3168 Wi-Fi + Bluetooth |
| Audio in / out | Logitech Yeti X, FiiO E10 DAC |
| Peripherals | Logitech G502 Lightspeed (solaar), Corsair K70 RGB TKL (ckb-next), EMEET Nova 4K cam |

## Desktop

| | |
|--|--|
| Window manager | [Sway](https://swaywm.org/) + [regreet](https://github.com/rharish101/ReGreet) |
| Bar / lock / notifications | [Waybar](https://github.com/Alexays/Waybar), [swaylock-effects](https://github.com/jirutka/swaylock-effects), [swaync](https://github.com/ErikReider/SwayNotificationCenter) |
| Window switcher | [swayr](https://git.sr.ht/~tsdh/swayr) (fuzzel backend) |
| Terminal / editor | [Ghostty](https://ghostty.org/), [micro](https://github.com/zyedidia/micro) |
| Launcher | [fuzzel](https://codeberg.org/dnkl/fuzzel) |
| File manager | [Nautilus](https://apps.gnome.org/Nautilus/) |
| Browser | [Firefox](https://www.mozilla.org/firefox/) |
| Shell | [zsh](https://www.zsh.org/) + [starship](https://starship.rs/) + [mise](https://mise.jdx.dev/) (node/pnpm/bun/python/uv) |
| Audio | [PipeWire](https://pipewire.org/) + [WirePlumber](https://pipewire.pages.freedesktop.org/wireplumber/) |
| Kernel / GPU stack | [Zen](https://github.com/zen-kernel/zen-kernel) kernel, Mesa RADV, [ROCm](https://rocm.docs.amd.com/) (`gfx1030` override), VA-API radeonsi |
| Theme | Tokyo Night (GTK, Qt, Ghostty, Firefox, Spotify) |
| Gaming | [Steam](https://store.steampowered.com/), Wine, emulators via [nix-gaming](https://github.com/fufexan/nix-gaming); Lutris, Heroic, Bottles, Prism Launcher, RuneLite |
| VR | Quest 2 over Wi-Fi: [WiVRn](https://github.com/WiVRn/WiVRn) + [WayVR](https://github.com/wayvr-org/wayvr) |
| Music | [Bitwig](https://www.bitwig.com/), [LMMS](https://lmms.io/), FL Studio (Wine), synth/effect/drum plugin packs |
| Security | [CrowdSec](https://www.crowdsec.net/) + firewall bouncer, key-only SSH, local pentest lab (tools, OpenVPN, vulnerable Docker targets) |
| Dev runtimes | [mise](https://mise.jdx.dev/) — pinned node/pnpm/bun/python/uv (`modules/dev/mise.nix`); projects use direnv + [uv](https://docs.astral.sh/uv/) sync |
| AI | [Ollama](https://ollama.com/), [ComfyUI](https://github.com/comfyanonymous/ComfyUI), [Open WebUI](https://openwebui.com/), [kiro-gateway](https://github.com/jwadow/kiro-gateway), [w-okada](https://github.com/w-okada/voice-changer) (RVC), [RisuAI](https://github.com/kwaroran/RisuAI), [AIRI](https://github.com/moeru-ai/airi), [Kiro Crew](https://github.com/kirodotdev/KiroCrew), [llmcord](https://github.com/jakobdylanc/llmcord), [OpenCode](https://opencode.ai/), voice (speaches, kokoro, [Fish Audio](https://github.com/kzndotsh/fish-audio-suite)) |

## Theme

| | |
|--|--|
| GTK | [Tokyonight-Dark](https://github.com/Fausto-Korpsvart/Tokyonight-GTK-Theme) |
| Qt | Kvantum [Tokyo Night](https://github.com/0xsch1zo/Kvantum-Tokyo-Night) |
| Icons | [TokyoNight-SE](https://github.com/ljmill/tokyo-night-icons) |
| Cursor | [Catppuccin Mocha Blue](https://github.com/catppuccin/cursors), size 24 |
| UI font | [Inter Nerd Font](https://rsms.me/inter/) |
| Mono font | [JetBrainsMono Nerd Font](https://www.nerdfonts.com/) |
| Emoji | Twitter Color Emoji |

Tokyo Night (Night). Same palette across [Sway](https://swaywm.org/), [Waybar](https://github.com/Alexays/Waybar), [swaync](https://github.com/ErikReider/SwayNotificationCenter), [swaylock-effects](https://github.com/jirutka/swaylock-effects), [Ghostty](https://ghostty.org/), [micro](https://github.com/zyedidia/micro), [btop](https://github.com/aristocratos/btop), [fzf](https://github.com/junegunn/fzf), [starship](https://starship.rs/), [lazygit](https://github.com/jesseduffield/lazygit), and [delta](https://github.com/dandavison/delta).

| | | |
|--|--|--|
| <img src="https://placehold.co/15x15/1a1b26/1a1b26.png"> background (`#1a1b26`) | <img src="https://placehold.co/15x15/16161e/16161e.png"> background dark (`#16161e`) | <img src="https://placehold.co/15x15/292e42/292e42.png"> surface (`#292e42`) |
| <img src="https://placehold.co/15x15/15161e/15161e.png"> black (`#15161e`) | <img src="https://placehold.co/15x15/3b4261/3b4261.png"> gutter (`#3b4261`) | <img src="https://placehold.co/15x15/545c7e/545c7e.png"> dark3 (`#545c7e`) |
| <img src="https://placehold.co/15x15/565f89/565f89.png"> comment (`#565f89`) | <img src="https://placehold.co/15x15/737aa2/737aa2.png"> dark5 (`#737aa2`) | <img src="https://placehold.co/15x15/9aa5ce/9aa5ce.png"> subtext (`#9aa5ce`) |
| <img src="https://placehold.co/15x15/a9b1d6/a9b1d6.png"> foreground dim (`#a9b1d6`) | <img src="https://placehold.co/15x15/c0caf5/c0caf5.png"> foreground (`#c0caf5`) | <img src="https://placehold.co/15x15/f7768e/f7768e.png"> red (`#f7768e`) |
| <img src="https://placehold.co/15x15/db4b4b/db4b4b.png"> red dark (`#db4b4b`) | <img src="https://placehold.co/15x15/ff9e64/ff9e64.png"> orange (`#ff9e64`) | <img src="https://placehold.co/15x15/e0af68/e0af68.png"> yellow (`#e0af68`) |
| <img src="https://placehold.co/15x15/9ece6a/9ece6a.png"> green (`#9ece6a`) | <img src="https://placehold.co/15x15/73daca/73daca.png"> teal (`#73daca`) | <img src="https://placehold.co/15x15/7dcfff/7dcfff.png"> cyan (`#7dcfff`) |
| <img src="https://placehold.co/15x15/27a1b9/27a1b9.png"> cyan dark (`#27a1b9`) | <img src="https://placehold.co/15x15/2ac3de/2ac3de.png"> light blue (`#2ac3de`) | <img src="https://placehold.co/15x15/89ddff/89ddff.png"> pale blue (`#89ddff`) |
| <img src="https://placehold.co/15x15/7aa2f7/7aa2f7.png"> blue (`#7aa2f7`) | <img src="https://placehold.co/15x15/bb9af7/bb9af7.png"> purple (`#bb9af7`) | <img src="https://placehold.co/15x15/ff007c/ff007c.png"> pink (`#ff007c`) |

## Keybinds

`$mod` is **Alt**. Full set: [`modules/desktop/sway/keybinds.nix`](modules/desktop/sway/keybinds.nix).

| Key | Action |
|--|--|
| `Alt + Return` | Terminal ([ghostty](https://ghostty.org/)) |
| `Alt + d` | Launcher ([fuzzel](https://codeberg.org/dnkl/fuzzel)) |
| `Alt + grave` | Window switcher ([swayr](https://git.sr.ht/~tsdh/swayr)) |
| `Alt + c` | Color picker to clipboard ([wl-color-picker](https://github.com/jgmdev/wl-color-picker)) |
| `Alt + period` | Emoji picker ([bemoji](https://github.com/marty-oehme/bemoji/)) |
| `Alt + Shift + v` | Clipboard history ([cliphist](https://github.com/sentriz/cliphist)) |
| `Alt + Shift + n` | Toggle notifications ([swaync](https://github.com/ErikReider/SwayNotificationCenter)) |
| `Print` | Whole screen to clipboard |
| `Ctrl + Print` | Region to [satty](https://github.com/gabm/Satty) |
| `Alt + Shift + s` | Region upload to Zipline |
| `Alt + s` / `w` / `e` | Stacking / tabbed / toggle split |
| `Alt + f` | Fullscreen |
| `Alt + Shift + space` | Toggle floating |
| `Alt + Shift + q` | Kill window |
| `Alt + Shift + l` | Lock ([swaylock-effects](https://github.com/jirutka/swaylock-effects)) |
| `Alt + Shift + r` | Reload [Sway](https://swaywm.org/) |
| `Alt + Shift + e` | Exit Sway (confirm) |

## Architecture

- Hosts import modules from **explicit lists** in each `configuration.nix`. Nothing is auto-discovered.
- [`lib/identity.nix`](lib/identity.nix) feeds NixOS hosts and Terranix (`infra/`).
- **Cloud** (`vps-plan`, `vps-apply`) provisions Hetzner, Cloudflare DNS, a Cloudflare Worker, and named tunnels from the desktop (`kiro`, `files`, `crew`). `crew` sits behind Cloudflare Access (email one-time PIN). **NixOS** (`vps-install`, `vps-switch`) is a separate step.
- **Secrets**: sops ciphertext in `secrets/`; sops-nix decrypts it to `/run/secrets` at activation. Private age keys stay out of git.
- **Substituters**: desktop + VM import [`modules/nix/default.nix`](modules/nix/default.nix), which adds Cachix caches (including [nix-gaming](https://github.com/fufexan/nix-gaming)). No separate Cachix CLI install; VPS uses minimal nix settings only.

## Layout

```
flake.nix          inputs, hosts, deploy apps
hosts/             desktop, hardened-vm, windows-vm, vps
modules/           NixOS modules (desktop, ai, gaming, …)
packages/          kiro-gateway, crankshaft, session-desktop, …
infra/             Hetzner + Cloudflare (Terranix → OpenTofu)
secrets/           sops ciphertext
lib/identity.nix   username, domain, SSH public key, named tunnels
topology.nix       nix-topology diagram extras
docs/              external reference links
```

Flake outputs (hosts, packages, apps):

```bash
nix flake show .
```

## Commands

| Goal | Command |
|------|---------|
| Apply desktop | `nh os switch ~/dotfiles` |
| Eval desktop | `nix build .#nixosConfigurations.ikigai.config.system.build.toplevel` |
| Build hardened-vm image | `nix run .#vm-install` (disko image build is currently broken, see [AGENTS.md](AGENTS.md)) |
| Stage Windows 11 disk + ISO | `nix run .#windows-vm-install -- /path/to/Win11.iso` then attach hdc (see [`hosts/windows-vm/AGENTS.md`](hosts/windows-vm/AGENTS.md)) |
| VPS plan (DNS/Hetzner) | `nix run .#vps-plan` |
| VPS apply | `nix run .#vps-apply` |
| VPS destroy | `nix run .#vps-destroy` |
| Crew tunnel + Access only | `nix run .#crew-plan` / `nix run .#crew-apply` |
| VPS install (wipes disk) | `nix run .#vps-install -- root@<ip>` |
| VPS switch (installed) | `nix run .#vps-switch -- root@<ip>` |
| Sync tunnel creds | `nix run .#vps-tunnels-sync` |
| Render topology SVGs | `nix run .#topology-render` |
| Change a desktop secret | `sops secrets/desktop.yaml`, then `nh os switch ~/dotfiles` ([all files](secrets/AGENTS.md)) |
| Reinstall the desktop | From a NixOS USB stick: [`hosts/desktop/AGENTS.md`](hosts/desktop/AGENTS.md#reinstall-from-scratch) |
| Validate flake | `nix flake check --no-build` |
| Lint Nix | `statix check .` && `deadnix . --exclude references archive` |

The `vps-*` and `crew-*` apps decrypt `secrets/infra.env` (Hetzner + Cloudflare tokens, Cloudflare account ID, and the Access email list) and `vps-install` decrypts `secrets/operator.yaml`, so they need the admin age key. Everything else is self-contained in the flake.

## Docs

- [AGENTS.md](AGENTS.md) — module map, sops, boundaries
- [hosts/windows-vm/AGENTS.md](hosts/windows-vm/AGENTS.md) — Win11 libvirt guest (ISO, virtio drivers, Spice)
- [docs/resources.md](docs/resources.md) — external docs tied to config in this flake

## Credits

Upstream work this config builds on. If I missed you, reach out.

- [@enkia](https://github.com/enkia) — Tokyo Night palette
- [@Fausto-Korpsvart](https://github.com/Fausto-Korpsvart) — Tokyonight GTK theme
- [@ljmill](https://github.com/ljmill) — Tokyo Night SE icons
- [@0xsch1zo](https://github.com/0xsch1zo) — Kvantum Tokyo Night
- [@catppuccin](https://github.com/catppuccin/cursors) — Mocha Blue cursors
- [@fufexan](https://github.com/fufexan/nix-gaming) — nix-gaming (Steam, wine-tkg)
- [@Mic92](https://github.com/Mic92/sops-nix) — sops-nix
- [@nix-community](https://github.com/nix-community) — disko, nh, nixos-anywhere
- [@akai-hana](https://github.com/akai-hana/dotfiles/) — min-max tuning inspiration
