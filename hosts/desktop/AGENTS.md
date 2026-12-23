# AGENTS.md — hosts/desktop

> Scope: `hosts/desktop` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Primary desktop — Zen kernel, AMD RX 6700 XT, Sway, local AI stack.

## Quick facts

- Desktop host imports via explicit imports
- **Verify:** `nix build .#nixosConfigurations.ikigai.config.system.build.toplevel`

## Files
| File | Role |
|------|------|
| `configuration.nix` | Module imports, gaming / music / `ai.voice` / `ai.risuai` / `ai.airi` / `ai.kirocrew` / `ai.llmcord` / `lab` flags, locale |
| `user.nix` | Desktop NixOS user (`kaizen`, uid **1002** + groups) |
| `disko.nix` | Disk layout for the installer only (`disko.enableConfig = false`). Recreates the UUIDs in `hardware-configuration.nix`; change both together |
| `install.nix` | `nix run .#desktop-install` script (wipe + install from a USB stick) |
| `hardware-configuration.nix` | LUKS NVMe root, `/boot` vfat, `kvm-amd`, no swap |

## Imported modules
wrappers, nix, desktop+sway (XDG/keyring/gnupg/sudo/fonts in desktop barrel), boot, hardware, shell, programs (includes Spicetify), services (pulls in `ai/`), `hosts/hardened-vm/nixvirt.nix` + `hosts/windows-vm/nixvirt.nix` (libvirt domains), `hardening/ssh.nix` + `baseline.nix` + `crowdsec.nix` (not sysctl), network, packages, dev, gaming, music, wine, **lab**

## Reinstall from scratch

**Erases the Samsung 970 only** (matched by serial). Back up `/home` first: it is on that disk.

1. Before: back up files that are not in git (`~`, `infra/state/kzn/`, app logins). Check that 1Password opens on another device; you need its email, Secret Key and password.
2. Write the minimal NixOS ISO to a USB stick and boot it in UEFI mode. Wi-Fi: `nmtui`. Bigger text: `setfont ter-v32n`.
3. Run:

   ```bash
   sudo nix --extra-experimental-features 'nix-command flakes' run github:kzndotsh/dotfiles#desktop-install
   ```

4. It asks for the 1Password sign-in, a login password, `ERASE`, and a disk passphrase. All checks run before the wipe.
5. Remove the USB stick, `reboot`, then restore your files.
6. To edit secrets again: sign in to the 1Password app and turn on Settings > Developer > Integrate with 1Password CLI.

- It installs what is on GitHub: push first.
- Without 1Password: `--key-file <copy of /var/lib/sops-nix/key.txt>`.
- New drive: update `device` in `disko.nix`.
- It refuses to run on the installed PC (the disk is in use).

## Host-only options
- `time.timeZone = America/New_York`, `i18n.defaultLocale = en_US.UTF-8`
- `stateVersion = "26.05"`
- `networking.hostName = config.my.hostName`, permanent Ethernet MAC (overrides shared random MAC)
- `topology.self` — manual `enp5s0`, `wlp4s0`, `virbr0`, `docker0`, `cf-tunnel` interfaces + `services` (kiro-gateway, copyparty, ComfyUI, qBittorrent); NM/Docker have no nix-topology extractors
- sshd `PermitRootLogin = no`; TCP forwarding stays OpenSSH default (yes). VPS pins forwarding off.
- Gaming: Lutris, Heroic, Bottles, Prism Launcher, RuneLite, `audio.lowLatency`, `vr.enable` (WiVRn + WayVR for Quest 2 — start with `systemctl --user start wivrn`; see [`modules/gaming/AGENTS.md`](../../modules/gaming/AGENTS.md))
- Voice: `ai.voice` — speaches + kokoro (Docker) + fish (native `fish-audio-suite-proxy` service, not Docker) on; moss / chatterbox off; Open WebUI STT=speaches TTS=fish
- w-okada: `ai.wOkada` on; `w-okada` starts the user unit (one instance); `--stop` to kill; login autostart is `server.enable` (off); S. Threshold **0.0001** (not `0.00001`); do not change UI CHUNK (Nix 128)
- Lab: `lab.enable` on; VPN/capture default on; vuln Docker targets on (not autostart) — ports in [`modules/lab/AGENTS.md`](../../modules/lab/AGENTS.md)

## Flake
`nixosConfigurations.ikigai` + NixOS modules from `wrappers` (system-wrappers), `NixVirt`, `spicetify-nix`, `nix-topology`, `fish-audio-suite` + read-only pkgs. Identity: `lib/identity.nix`.

## Verify
```bash
nh os switch ~/dotfiles
nix build .#nixosConfigurations.ikigai.config.system.build.toplevel
ls -l /nix/var/nix/profiles/system   # must be TODAY — else bootloader was not updated
```

`nh os switch` runs `switch-to-configuration test` first (live users only). If you reboot before the **switch** step finishes, systemd-boot stays on an old generation and greeter may miss `kaizen`. Confirm a new `system-NNN-link` dated today before reboot.

`/tmp` is tmpfs (`boot.tmp.useTmpfs`). A flake copy there is gone after reboot; a real generation lives in `/nix/store` + `/nix/var/nix/profiles/system` only if `nixos-rebuild switch` (not `test`) finished. Always switch from `~/dotfiles` after `chmod 711 ~` so other users in `users` can traverse to `dotfiles`.

Auto-login (`greetd` `initial_session`) is **off** in `modules/desktop/sway/default.nix` so a missing user cannot lock you out of ReGreet. Re-enable there if you want it.

## AI stack (via `modules/ai/`)
128 GB RAM + RX 6700 XT 12 GB. See [`modules/ai/`](../../modules/ai/) for Ollama / ComfyUI / kiro-gateway / Kiro Crew (`:5476`) / RisuAI (Docker `:6001`) / AIRI (Docker `:6100`).

## Related

- [`hosts/windows-vm/AGENTS.md`](../windows-vm/AGENTS.md) — Win11 guest (ISO attach, viostor/NetKVM, Spice)
- [`modules/AGENTS.md`](../../modules/AGENTS.md)
- [`Root AGENTS.md`](../../AGENTS.md)

