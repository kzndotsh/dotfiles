# AGENTS.md — dev

> Scope: `modules/dev` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Developer tooling — git, direnv, Java (openjdk21), global mise (JS + Python), Cursor argv, Claude Code global memory, OpenAI Codex CLI. Desktop only (hardened-vm does not import this dir).

## Files

| File | Role |
|------|------|
| `default.nix` | direnv + nix-direnv; system Java (`programs.java` openjdk21 + `JAVA_HOME` session var); imports `cursor.nix`, `git.nix`, `mise.nix`, `claude.nix`, `codex.nix` |
| `git.nix` | git + LFS, delta pager, global excludes (store); `core.fsmonitor` / `untrackedCache` off (Cursor/agent writes); `core.editor` = micro; lazygit file edits stay on micro; global-scope `~/.config/git/{identity,allowed_signers}` (tmpfiles `f+`, rewritten each switch) + writable `~/.config/git/config` that includes `identity` |
| `cursor.nix` | tmpfiles → store symlinks for `argv.json`, `.cursor/worktrees.json`, `.cursor/rules/worktree.mdc`, `.cursor/setup-worktree-unix.sh` under `config.my.dotfilesDir`; `DOTFILES_DIR` env |
| `claude.nix` | Claude Code global memory: `claude/global.md` + `claude/rules/*.md` → `~/.claude/` and `~/.claude-2/` as real files (activation script `install`, rewritten each switch; tmpfiles `f+` fails on long content) |
| `codex.nix` | `dev.codex.*`: Codex CLI (llm-agents.nix) + `bubblewrap`; defaults in `/etc/codex/config.toml` (system layer, `nixos` permissions profile, MCP servers, built-in OSC 9 notifications, `file_opener = "none"`); `~/.codex/AGENTS.md` built from `claude/global.md` + `claude/rules/` (activation script); optional ChatGPT desktop, `codex-acp`, `codex-auth` |
| `mise.nix` | Global mise: `config.toml` + `conf.d/{nodejs,python}.toml`; `scriptingRequirements` for agent one-shot libs; oneshot `mise-global-tools` |

## Gotchas

- `argv.json`, `.cursor/worktrees.json`, `.cursor/setup-worktree-unix.sh`, and `.cursor/rules/worktree.mdc` are **store symlinks** via `systemd.tmpfiles.rules` (updated on switch). Do not hand-edit — change `cursor.nix`. `.cursor/` stays gitignored.
- Worktree setup ([Cursor docs](https://cursor.com/docs/configuration/worktrees)): `direnv allow`, `nix flake check --no-build`, statix, deadnix. `worktree.mdc` forces agents to run setup (Cursor 3.x may skip `worktrees.json` otherwise).
- `programs.direnv.enableZshIntegration = false` — direnv hook is in `modules/shell/zsh.nix` `shellInit` so Cursor agent non-interactive shells load flake env.
- `DOTFILES_DIR` env points at `config.my.dotfilesDir` for scripts/agents.
- Git signing uses `op-ssh-sign` — needs 1Password (`modules/programs/1password.nix`).
- `core.excludesfile` is a store path — edit patterns in `git.nix`, not `~/.gitignore`.
- Leave `core.fsmonitor` and `core.untrackedCache` off. The daemon skips Cursor/agent writes; `git status` then looks clean while the worktree is dirty.
- `core.editor` is `micro` (commit messages, `rebase -i`). Agents should use `git commit -m`, since micro blocks a non-interactive shell; lazygit file edits use `os.editPreset: micro`, not `core.editor`.
- Global identity + signing: some apps read only the global scope, and the Claude desktop app's Linux sandbox can't see `/etc/gitconfig` at all (its `/etc` is a tmpfs with a fixed set of entries; host `/etc` sits at `/.host-etc`, and NixOS `/etc/gitconfig` is a symlink into `/etc/static`). Without this, commits made there have no author and are silently unsigned. `git.nix` writes name/email/signing key, `gpg.format`, `op-ssh-sign`, `commit.gpgsign` and `allowedSignersFile` to `~/.config/git/identity` as a real file (sandbox docs warn symlinked git config can be unreadable). `~/.config/git/config` is created once (tmpfiles `f`, never overwritten) with `[include] path = identity`. op-ssh-sign + the 1Password agent work inside the sandbox. No Home Manager.
- Delta is `core.pager` only — no `diff.tool` (delta is not a `git difftool` backend).
- **mise** (`mise.nix`): single entry point for global tool pins. Edit `conf.d/nodejs.toml` / `conf.d/python.toml` fragments in Nix — not `~/.config/mise/` by hand. Session PATH + home prefixes in `modules/desktop/xdg.nix` (`PYTHONUSERBASE`, `PIP_CONFIG_FILE`, `UV_PYTHON_DOWNLOADS=never`, `~/.local/share/python/bin`; uv uses XDG → `~/.cache/uv`, `~/.local/share/uv`, `~/.config/uv`). **Scripting libs** (requests, httpx, loguru, mcp, …) are pinned in `scriptingRequirements` inside `mise.nix` and installed into global mise python by `mise-global-tools`. **Python CLIs** (`ipython`, `httpie`): nixpkgs in [`../shell/default.nix`](../shell/default.nix). After pin changes: `systemctl --user restart mise-global-tools` or `mise install`. No repo-root `mise.toml`. Compiled wheels need `programs.nix-ld` libs in [`../programs/nix-ld.nix`](../programs/nix-ld.nix). **`UV_PYTHON` overrides `VIRTUAL_ENV`:** mise exports `UV_PYTHON` (global mise python), so `VIRTUAL_ENV=… uv pip install` installs into the **global** interpreter. For a scratch venv always pass `uv pip install --python <venv>/bin/python`. mise Python TLS errors (`/etc/ssl/cert.pem` missing): see the SSL fix in [`../desktop/AGENTS.md`](../desktop/AGENTS.md#tls-certs-xdgnix).
- **mise shims**: `~/.local/share/mise/shims` on session PATH; `shellInit` runs `mise activate zsh --shims` (Cursor agent); interactive shells run full `mise activate zsh` in `zsh.nix`.
- **System formatters/linters** (nixpkgs, available everywhere): `nixfmt` (Nix), `ruff` (Python), `shellcheck` + `shfmt` (shell), `taplo` (TOML), `yamllint` (YAML), `markdownlint-cli2` + `mdformat` (Markdown), `prettier` (JS/TS/JSON/CSS/HTML/MD), `typos` (spell check). Defined in [`../packages/default.nix`](../packages/default.nix).
- **Claude memory** (`claude.nix`): edit `claude/global.md` and `claude/rules/*.md` here, never `~/.claude*/CLAUDE.md` (overwritten on switch). Source is named `global.md`, not `CLAUDE.md`, so Claude Code does not load it as a subdirectory memory file inside this repo. Real files, not `L+` symlinks: Cowork desktop sessions skip a symlinked `~/.claude/CLAUDE.md` and rules that point outside the workdir. Both dirs get it because the `claude2` alias / `claude-desktop2` use `~/.claude-2`. New `.md` files in `claude/rules/` are picked up automatically. `settings.json` is not managed (Claude Code writes it) apart from `claudeMdExcludes` and the sound hooks: merge `claude/settings.snippet.json` by hand into both dirs.
- **Codex** (`codex.nix`): Nix owns `/etc/codex/config.toml`, never `~/.codex/config.toml` (Codex writes project trust, `codex mcp add` and `/model` there, and user values beat system ones). `~/.codex/AGENTS.md` is regenerated each switch from the Claude sources: the `## Models and agents` section and `@` imports are dropped, rules lose `paths:` frontmatter. Sandbox is the custom `nixos` profile (extends `:workspace`): denies reads of `~/.secrets`, `~/.config/sops`, `/run/secrets.d`, `/mnt/crypt` and workspace `.env*`; writes `~/.cache/nix`; network off (`dev.codex.sandbox.network`). Nix evals still work because the daemon fetches. Linux deny globs need `glob_scan_max_depth`, or Codex warns at startup. Brave MCP reads `/run/secrets/brave-api-key` at runtime; Kaggle MCP is off until `codex mcp login kaggle`. `codex update` can't replace the store path; bump the `llm-agents` input. ChatGPT desktop gets `--password-store=gnome-libsecret` and its `.desktop` drops the http(s) handlers so it never becomes the browser; hicolor icons are generated from the 1024px pixmap (upstream ships none, so fuzzel showed no icon).
- Test config without switching: copy the built `/etc/codex/config.toml` to a temp `CODEX_HOME` outside `/tmp`, then `codex doctor --all` and `codex sandbox -P nixos -C <dir> -- <cmd>`.

## Related

- [`modules/programs/AGENTS.md`](../programs/AGENTS.md)
- [`modules/desktop/AGENTS.md`](../desktop/AGENTS.md)
- [`Root AGENTS.md`](../../AGENTS.md)
