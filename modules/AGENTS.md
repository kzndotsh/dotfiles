# AGENTS.md — modules

> Scope: `modules/` — inherits [`AGENTS.md`](../AGENTS.md) unless noted.

NixOS modules for desktop (+ cherry-picked for hardened-vm). Identity lives in [`../lib/identity.nix`](../lib/identity.nix); the NixOS wrapper is [`identity.nix`](identity.nix) (`config.my.*`).

## Subsystems
| Dir | Purpose |
|-----|---------|
| `identity.nix` | `config.my.*` defaults from `lib/identity.nix` (imported via flake, not this list) |
| `secrets.nix` | Desktop sops-nix base: key file and tunnel credential files. Services declare their own secrets |
| `3d/` | Blender (HIP Cycles via `pkgsRocm`), f3d, MeshLab, Material Maker, GLB/texture pipeline CLIs (`threeD.*`) |
| `ai/` | Ollama, ComfyUI, Open WebUI, voice, kiro-gateway, kirocrew, llmcord, opencode, airi, risuai, w-okada |
| `audio/` | PipeWire + WirePlumber (Yeti X, FiiO) |
| `boot/` | systemd-boot, Zen kernel, sysctl, udev, zram/THP |
| `desktop/` | greetd/regreet, theme, fonts, XDG/session, keyring, gnupg, workstation sudo |
| `desktop/sway/` | Full Sway session |
| `dev/` | git (1Password sign), direnv, global mise (JS/Python/uv), Cursor argv |
| `gaming/` | Steam, emulators, RuneLite, crankshaft, WiVRn/WayVR Quest VR (Wine stack is `wine/`) |
| `lab/` | Security / OSINT nixpkgs tools, NM VPN, 11 optional loopback Docker targets (`lab.targets.*`: dvwa … railsgoat) |
| `music/` | DAWs, plugins, yabridge, audio production tools |
| `hardening/` | VPS whole dir. Desktop imports `ssh.nix` + `baseline.nix` + `crowdsec.nix` (not `sysctl.nix`). |
| `hardware/` | AMDGPU, ROCm, LACT, Bluetooth (Blueman, LibrePods for AirPods), Solaar |
| `network/` | NetworkManager, IPv4-only, DoT |
| `nix/` | substituters, registry, GC off |
| `packages/` | Desktop-only systemPackages (flat list) |
| `programs/` | Desktop barrel (1Password, Firefox, nh, SSH, Spicetify). VM imports `firefox.nix` only. |
| `services/` | Desktop barrel: Docker, libvirt, Vagrant, copyparty, daemons, gdrive, tor, qui, qbittorrent, polkit, AI (not sshd) |
| `voice/` | Local voice backends: whisper.cpp ROCm STT (Kokoro lives in `ai/voice.nix`) |
| `shell/` | zsh, starship, fzf |
| `wrappers/` | nix-wrappers (fuzzel, ghostty, profanity, btop, micro, lazygit) |
| `wine/` | Shared Wine stack (wine-tkg, winetricks, Xft rendering) |

## Adding a module

Append path to `hosts/desktop/configuration.nix` imports list.

## Related

- [`hosts/desktop/AGENTS.md`](../hosts/desktop/AGENTS.md)
- [`hosts/windows-vm/AGENTS.md`](../hosts/windows-vm/AGENTS.md) — Win11 libvirt guest (imported by desktop)
- [`Root AGENTS.md`](../AGENTS.md)
