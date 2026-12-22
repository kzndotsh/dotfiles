---
paths:
  - "**/*.nix"
  - "**/flake.lock"
---

# Nix

- Format with `nixfmt` (RFC 166). 2-space indent, minimal module args (`{ pkgs, config, ... }`).
- After non-trivial edits run `statix check .` and `deadnix .` (exclude vendored dirs such as `references` and `archive`), then `nix flake check --no-build`.
- Verify a host builds with `nix build .#nixosConfigurations.<host>.config.system.build.toplevel` before calling it done. Don't `nixos-rebuild`/`nh os switch` unless I ask.
- No Home Manager. User-level files are placed with `systemd.tmpfiles.rules` (`L+` for store symlinks, `f+` when the target must be a real file). `f+` content goes through specifier substitution and fails ("File name too long") past a few KB; use an activation script with `install` for larger files.
- Never put secrets in the Nix store. Load them at runtime from a file path (sops-nix: `config.sops.secrets.<name>.path` or a `sops.templates` env file).
- Pin `hash`/`rev` on every `fetchFromGitHub`/`fetchurl`; get the hash with `lib.fakeHash` and read the mismatch, don't guess.
- Prefer `lib.mkDefault` in shared modules and explain any `lib.mkForce`.
- Don't run `nix flake update` wholesale; update a single input (`nix flake update <input>`) only when asked.
