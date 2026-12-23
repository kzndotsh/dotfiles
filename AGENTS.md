# AGENTS.md

**Cursor / repo guide** for agents working in this tree.


| Audience                 | Contract file           | Loaded as      |
| ------------------------ | ----------------------- | -------------- |
| **Cursor / repo agents** | `AGENTS.md` (this file) | Workspace root |


## Project Overview

NixOS dotfiles managing a desktop workstation, hardened VM, Windows 11 libvirt guest, and Hetzner VPS — fully declarative.

## File Tree

```
dotfiles/
├── flake.nix                  # inputs, outputs, apps, nixosConfigurations
├── flake.lock
├── README.md
├── .sops.yaml
├── .statix.toml
├── AGENTS.md
├── .github/                   # AGENTS.md only (no Actions workflows)
├── docs/                      # resources.md (reference links)
├── hosts/
│   ├── desktop/               # Sway/Wayland workstation (flake attr: ikigai)
│   ├── hardened-vm/           # Anti-forensics XFCE VM (LUKS, Tor, i2pd, tmpfs)
│   ├── windows-vm/            # Windows 11 libvirt guest (NixVirt XML; flake entry is a topology stub)
│   └── vps/                   # Hetzner cx33 (`#vps` = kzn.sh)
├── modules/                   # no `common/` — imported explicitly by hosts
│   ├── 3d/                    # Blender (HIP), f3d, MeshLab, Material Maker, glTF/texture pipeline
│   ├── identity.nix           # NixOS wrapper around lib/identity.nix (`config.my.*`)
│   ├── ai/                    # Ollama, ComfyUI, Open WebUI, voice, w-okada, kiro, kirocrew, llmcord, opencode, RisuAI, AIRI
│   ├── audio/ boot/ desktop/  # desktop/sway/ is the WM
│   ├── dev/ gaming/ hardware/
│   ├── hardening/             # VPS whole dir; desktop imports ssh.nix + baseline.nix + crowdsec.nix; VM none
│   ├── lab/                   # security tools, NM VPN, local vuln Docker targets
│   ├── music/ network/ nix/
│   ├── packages/ programs/ services/ shell/
│   ├── wine/ wrappers/
├── topology.nix               # nix-topology extras (internet, shared networks)
├── lib/
│   └── identity.nix           # Person + desktop (ikigai) + kzn.sh VPS
├── infra/                     # Terranix Nix; tofu state in `infra/state/kzn/`
├── packages/                  # one subdir per package (see packages/AGENTS.md)
├── secrets/vps.yaml           # encrypted VPS (kzn.sh)
├── secrets/desktop.yaml       # encrypted desktop service keys
├── secrets/cloudflared.yaml   # encrypted tunnel creds
├── secrets/operator.yaml      # encrypted VPS/admin keys, admin key only
├── secrets/infra.env          # encrypted OpenTofu tokens, admin key only
├── assets/wallpaper.png
└── references/                # vendored, read-only
```

## Retired (local `archive/`, gitignored)

Restore steps: `archive/README.md`.

- **Hermes** — Discord agent. Runtime: `~/.hermes-state/`, `~/.secrets/hermes-discord-bot-token`. kiro-gateway `:9000` stays.
- **SillyTavern** — RP UI (`:8400`). Do **not** enable upstream `services.sillytavern`.
- **SimpleX custom package** — desktop uses nixpkgs `simplex-chat-desktop`.
- **Fish TTS proxy + fish-voice-agent** (`packages/fish-*`) — replaced by the `fish-audio-suite` flake input (`services.fish-audio-suite-proxy` + `fish-voice` CLI).

## Per-directory `AGENTS.md` index

Every tracked directory has an **AGENTS.md** except generated `.terraform/`, vendored `references/*/` (root [`references/AGENTS.md`](references/AGENTS.md) only), and `packages/*/patches/`. Use the nearest one when editing that path.


| Area             | Start here                                                                                        |
| ---------------- | ------------------------------------------------------------------------------------------------- |
| Hosts            | `[hosts/AGENTS.md](hosts/AGENTS.md)` → `desktop/`, `vps/`, `hardened-vm/`, `windows-vm/` |
| Modules          | `[modules/AGENTS.md](modules/AGENTS.md)`                                                          |
| Infra / packages | `[infra/AGENTS.md](infra/AGENTS.md)`, `[packages/AGENTS.md](packages/AGENTS.md)`                  |
| Secrets / GitHub | `[secrets/AGENTS.md](secrets/AGENTS.md)`, `[.github/AGENTS.md](.github/AGENTS.md)`              |


## Where to look


| Task                       | Primary path                                                         | Notes                                        |
| -------------------------- | -------------------------------------------------------------------- | -------------------------------------------- |
| Rebuild desktop            | `hosts/desktop/configuration.nix`                                    | `nh os switch ~/dotfiles`                    |
| Add shared NixOS module    | `modules/<name>/` + import in `hosts/desktop/configuration.nix`      | No auto-discovery — explicit imports list    |
| Sway keybinds / bar / lock | `modules/desktop/sway/`                                              | `config.nix`, `keybinds.nix`, `waybar.nix`, … |
| Gaming / Steam / Wine      | `modules/gaming/`                                                    | Requires `nix-gaming` input + Cachix        |
| Quest VR (WiVRn / WayVR)   | `modules/gaming/vr.nix` (`gaming.vr`)                                | Quest 2 wireless; `systemctl --user start wivrn`, `wayvr --replace --show` |
| Music production           | `modules/music/`                                                     | See `music/AGENTS.md`                        |
| Blender / 3D               | `modules/3d/` (`threeD.*`)                                           | HIP Cycles via `pkgsRocm.blender`; see `3d/AGENTS.md` |
| Wine (shared)              | `modules/wine/`                                                      | wine-tkg; gaming + music                     |
| kiro-gateway / models      | `modules/ai/kiro-gateway.nix`, `packages/kiro-gateway/`              | `:9000`, `ai` group in `secrets/desktop.yaml` |
| llmcord (Discord bot)      | `modules/ai/llmcord.nix`                                             | `ai.llmcord`; `llmcord` group in `secrets/desktop.yaml` |
| Kiro Crew                  | `modules/ai/kirocrew.nix`, `kirocrew-mullvad.nix`, `packages/kirocrew/` | Loopback `:5476`, drives `kiro-cli`; Mullvad netns → **system** unit; `crew.kzn.sh` behind Cloudflare Access |
| OpenAI Codex CLI           | `modules/dev/codex.nix` (`dev.codex`)                                | `/etc/codex/config.toml` defaults + `~/.codex/AGENTS.md` from `modules/dev/claude/`; ChatGPT desktop behind `dev.codex.desktop.enable` |
| OpenCode                   | `modules/ai/opencode.nix`                                            | `~/.config/opencode/opencode.jsonc` (tmpfiles); Kiro provider → `:9000` |
| RisuAI / AIRI              | `modules/ai/risuai.nix`, `modules/ai/airi.nix`, `packages/{risuai,airi}/` | Docker `:6001` / `:6100`; `systemctl start docker-risuai` / `docker-airi` |
| Local LLM / image gen      | `modules/ai/`                                                        | Ollama `:11434`, ComfyUI `:8188`             |
| Local voice backends       | `modules/voice/` (`voice.enable`)                                    | whisper.cpp ROCm `:2022` + Kokoro `:8880`; see `voice/AGENTS.md` |
| Voice (STT + TTS)          | `modules/ai/voice.nix` + `ai.voice` in desktop host                  | Open WebUI follows `openWebui.stt` / `tts`; Fish proxy `:8849` + `fish-voice` CLI from `fish-audio-suite` |
| Security lab               | `modules/lab/` (`lab.*` in desktop host)                             | Tools, NM OpenVPN, vuln Docker targets on localhost (not autostart) |
| Google Drive               | `modules/services/gdrive.nix`                                        | rclone automount `/mnt/gdrive`; token in `~/.config/rclone/rclone.conf` |
| Realtime RVC (w-okada)     | `modules/ai/w-okada.nix` + `ai.wOkada`                              | `w-okada-setup` once                         |
| Themed CLI wrappers        | `modules/wrappers/`                                                  | fuzzel, ghostty, profanity, btop-rocm, micro, lazygit, gitkraken |
| Global JS/Python (mise)    | `modules/dev/mise.nix`, `modules/desktop/xdg.nix`                      | Pins in Nix; `systemctl --user restart mise-global-tools` after changes |
| VPS service / DNS          | `hosts/vps/configuration.nix`, `infra/cloudflare.nix`              | sops secrets                                 |
| Provision / destroy VPS    | `infra/state/kzn/`                                                   | `nix run .#vps-plan` (`secrets/infra.env`)   |
| Hardened VM image          | `hosts/hardened-vm/`, `nix run .#vm-install`                         | LUKS passphrase → `/tmp/luks-password`       |
| Windows 11 libvirt guest   | `hosts/windows-vm/`                                               | ISO + viostor/NetKVM/guest tools: `hosts/windows-vm/AGENTS.md` |
| Custom flake package       | `packages/`, `flake.nix` outputs                                     | Pin hashes on src/patch changes              |
| Desktop secrets            | `modules/secrets.nix`, `secrets/desktop.yaml`                        | `sops secrets/desktop.yaml`; see `secrets/AGENTS.md` |
| VPS secrets                | `secrets/vps.yaml`                                                   | `sops secrets/vps.yaml`                      |
| Lint Nix                   | repo root                                                            | `statix check .`, `deadnix . --exclude references archive` |
| Infra SVG                  | `topology.nix` + flake `topology.x86_64-linux`                      | `nix build .#topology.x86_64-linux.config.output` |


## Boundaries

### Always (without asking)

- Run `statix check .` and `deadnix . --exclude references archive` after non-trivial Nix edits
- Run `nix build` or `nix flake check --no-build` for the host(s) you touched
- Edit the **nearest** `AGENTS.md` when structure, imports, or workflows in that directory change
- Use 2-space Nix indent, Tokyo Night for desktop UI modules

### Ask first

- `nh os switch` / deploy to desktop (unless kaizen explicitly requested)
- VPS tofu apply/destroy / install, or editing `secrets/vps.yaml`
- `lib.mkForce` on hardened-vm or security-sensitive defaults — explain tradeoff

### Never

- Commit age private keys, `.env.*`, initrd host keys, or any plaintext token
- Hand-edit `infra/state/kzn/config.tf.json` (Terranix generates it)
- Edit `references/` vendored trees — copy patterns into `modules/` or `hosts/`
- Put secrets in `AGENTS.md`

## Definition of done

Before marking a dotfiles task complete:

- Nix change builds: `nix build .#nixosConfigurations.<host>.config.system.build.toplevel` (hardened-vm: `toplevel`; disko image build currently fails)
- `statix check .` and `deadnix . --exclude references archive` pass (or only pre-existing issues documented)
- Nearest `AGENTS.md` updated if imports, paths, commands, or gotchas changed
- No secrets or credentials in the diff
- If desktop deploy was requested: `nh os switch ~/dotfiles` succeeded (or failure reported with logs)
- Summarize what changed and which host(s) need rebuild/switch

## Documentation duties

- Update the **nearest** `AGENTS.md` when structure, imports, paths, or commands change
- When AGENTS and Nix comments disagree: **AGENTS** = gotchas/don'ts; **Nix** = one-line why
- Root index tables here when adding hosts, modules, or flake apps

## Conventions

- Per-directory `AGENTS.md` — scope line, verify command, gotchas; don't duplicate Nix comment blocks
- No Home Manager — system-level NixOS modules only
- Nix: 2-space indent; simple `# section` comments; minimal module args
- Tokyo Night theme; security/privacy-first; sops-nix for VPS secrets; 1Password SSH on desktop only

## Commands

- `nh os switch ~/dotfiles` — desktop (flake attr `ikigai`)
- `nix run .#desktop-install` — **wipes the Samsung 970** and reinstalls ikigai; USB stick only (see `hosts/desktop/AGENTS.md`)
- `nix build .#nixosConfigurations.hardened-vm.config.system.build.diskoImages` — VM image (currently fails: vmTools `kernel-modules` has no `target`; verify with `.toplevel`)
- `nix build .#nixosConfigurations.vps.config.system.build.toplevel` — kzn VPS eval
- `nix flake check --no-build` — validate flake
- `nix run .#vps-plan` / `vps-apply` / `vps-destroy` — OpenTofu (`secrets/infra.env`, `infra/state/kzn/`); does not install NixOS
- `nix run .#crew-plan` / `crew-apply` — same, `-target`ed to the crew tunnel + Cloudflare Access only
- `nix run .#vps-install -- root@<ip>` — nixos-anywhere (age key + initrd host key from `secrets/operator.yaml`)
- `nix run .#vps-switch -- root@<ip>` — remote switch on installed VPS
- `nix run .#vps-tunnels-sync` — `secrets/cloudflared.yaml` from tofu output for each `identity.namedTunnels` entry (kiro, files, crew); rebuild the desktop after
- `nix run .#vm-install` — hardened-vm disko → libvirt (sudo)
- `nix run .#windows-vm-install -- /path/to/Win11.iso` — 128G qcow2 + copy ISO to pool (sudo); attach hdc yourself (see `hosts/windows-vm/AGENTS.md`)
- `nix run .#topology-render` — build SVGs to `/tmp/nix-topology-out` (IFD; overlay only on `topologyPkgs`)
- `nix build .#topology.x86_64-linux.config.output` — same without opening the viewer
- `sops secrets/vps.yaml` — edit VPS secrets

## Module structure

- Desktop imports ALL common modules via explicit list in `hosts/desktop/configuration.nix` — no auto-discovery
- Desktop base (`desktop/default.nix`): greetd/regreet, theme, fonts, audio, XDG/session, keyring, gnupg, workstation sudo
- WM-specific config lives in subdirectories (e.g. `desktop/sway/`) imported separately by the host
- Audio is its own top-level module (`audio/`) — `pipewire.nix` + `wireplumber.nix`
- Hardened-VM cherry-picks modules (nix, shell, network, firefox, theme, fonts, docker) — not `hardening/` or `desktop/default.nix`
- VPS `#vps` is the kzn.sh slim stack (`identity.vpsDns`)
- `specialArgs.identity` is `lib/identity.nix`; VPS flake overlays `hostName = vpsHostName` + `sopsFile`
- Desktop AI stack: `modules/services/default.nix` → `modules/ai/`
- Global dev runtimes: `modules/dev/mise.nix` (pinned node/pnpm/bun/python/uv + agent scripting libs); session PATH/prefixes in `modules/desktop/xdg.nix`; compiled Python wheels need `modules/programs/nix-ld.nix`

## Host constraints

- **Desktop**: Zen kernel, AMD RX 6700 XT (`gfx1031`, ROCm `gfx1030` override), 1Password SSH agent, firewall **on** (all ports), NetworkManager, Ollama ROCm. Hypervisor for hardened-vm + windows-vm
- **Hardened-VM**: GPT + 1M BIOS-boot (EF02) partition, GRUB on `/dev/vda`, `lib.mkForce` for shared-module overrides, IPv6 off, LUKS via `/tmp/luks-password` at image build
- **Windows-VM**: libvirt domain is NixVirt XML; `nixosConfigurations.windows-vm` is only a nix-topology stub (not bootable). 32 GiB / 7 pinned vCPU / 128 GiB virtio-blk; no 6700 XT passthrough
- **VPS**: GRUB EFI `/dev/sda`, `users.mutableUsers = false`, auto-upgrade disabled (LUKS)

## Secrets

sops-nix on desktop and VPS; both decrypt with `/var/lib/sops-nix/key.txt`. Files, keys and how to add a secret: [`secrets/AGENTS.md`](secrets/AGENTS.md).

## Deploy gotchas

- `secrets/infra.env` — Hetzner + Cloudflare for kzn.sh only
- `infra/state/kzn/config.tf.json` is generated — never edit manually
- Flake apps use `vps-*` names but cwd/state is `infra/state/kzn/` + `secrets/infra.env`
- Caddy `withPlugins` hash must match plugin version exactly
- VPS LUKS unlock: `ssh -p 2222 root@<ip>` then `systemd-tty-ask-password-agent`; SSH on 22 after boot

## Notes

- Flake inputs: nixpkgs (unstable), disko, NixVirt, terranix, sops-nix, nix-wrappers, kiro-gateway, nix-gaming, spicetify-nix, findDupeTracks, cratedigger, cratesorter, grok-bot, llmcord, nix-topology, fish-audio-suite, llm-agents (claude-desktop; numtide cache in `modules/nix`)
- `references/` is read-only — not part of the build
- Git signing: 1Password SSH (`op-ssh-sign`); user/email from `lib/identity.nix`
