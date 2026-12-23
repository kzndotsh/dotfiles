# AGENTS.md — secrets

> Scope: `secrets` — inherits [`AGENTS.md`](../AGENTS.md) unless noted.

sops ciphertext, safe to commit. **Key names in the YAML and env files stay readable** in this public repo; values do not. If a name would reveal a service you have not made public, put it in `personal.enc`.

## Files

| File | Opened by | Contents |
|------|-----------|----------|
| `desktop.yaml` | admin, ikigai | Desktop service keys, grouped per app (`ai`, `llmcord`, `copyparty`, …) |
| `cloudflared.yaml` | admin, ikigai | Tunnel credentials for `kiro` / `files` / `crew`, written by `vps-tunnels-sync` |
| `operator.yaml` | admin only | VPS age keys, VPS initrd host key, Synapse admin token. Never decrypted at boot |
| `personal.enc` | admin only | Keys no Nix module uses, plus the login password hash. One opaque blob, so key names are hidden too. `sops secrets/personal.enc` |
| `infra.env` | admin only | OpenTofu tokens for the `vps-*` and `crew-*` apps |
| `vps.yaml` | old admin, VPS | Cloudflare, Coturn, Authelia, Zipline, Synapse (classical age, not post-quantum) |

## Keys

- Admin: only in 1Password ("sops admin age keys"). `SOPS_AGE_KEY_CMD` (set in `modules/secrets.nix`) fetches it on each `sops` call; approve the 1Password prompt. Needs 1Password > Settings > Developer > Integrate with 1Password CLI. Do not recreate `~/.config/sops/age/keys.txt`
- Desktop: `/var/lib/sops-nix/key.txt`, root only (1Password: "sops ikigai host age key")
- VPS: `/var/lib/sops-nix/key.txt` on the VPS, installed by `vps-install` from `operator.yaml`

## Change a secret

Run from `~/dotfiles` (sops finds `.sops.yaml` from there). It opens decrypted in `$EDITOR` and re-encrypts on save.

1. Edit the file that holds it:
   - used by a desktop service: `sops secrets/desktop.yaml`
   - a key whose name is hidden, or that nothing in Nix uses: `sops secrets/personal.enc`
   - VPS and admin keys: `sops secrets/operator.yaml`; OpenTofu tokens: `sops secrets/infra.env`
2. Commit the file.
3. For `desktop.yaml` only: `nh os switch ~/dotfiles`. System services that use the key restart themselves.
4. If Copyparty or a tunnel uses it: `systemctl --user restart copyparty cloudflared-kiro cloudflared-files cloudflared-crew`

Print one value: `sops decrypt --extract '["ai"]["FISH_API_KEY"]' secrets/desktop.yaml`

Used outside this repo: `~/Projects/thinktank/newsbot` reads `/run/secrets/ai/PROXY_API_KEY`.

## Add a desktop secret

1. `sops secrets/desktop.yaml`
2. Next to the service, declare `sops.secrets."group/NAME" = { };`. Use `.path`, or a `sops.templates` env file with `restartUnits`.
3. Set `owner` only when something running as the desktop user reads it.

## Rules

- Give a service only the keys it uses. Do not share one env file between services.
- Files owned by the desktop user are readable by anything that user runs. Kiro Crew and Codex are blocked from `/run/secrets.d` in their own modules.
- User units do not restart on a secret change (`restartUnits` covers system units only).
- Do not add a classical `age1…` recipient to a post-quantum file. `sops updatekeys` after editing recipients in `../.sops.yaml`.
- Removing a recipient does not protect old git history: rotate the value itself.
- Verify: `nix build .#nixosConfigurations.ikigai.config.system.build.toplevel` (fails if a declared key is missing from the file)

## Related

- [`modules/secrets.nix`](../modules/secrets.nix)
- [`hosts/vps/AGENTS.md`](../hosts/vps/AGENTS.md)
