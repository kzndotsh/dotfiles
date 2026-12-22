# Global instructions (Logan / kaizen)

<!-- Deployed from ~/dotfiles/modules/dev/claude/global.md by claude.nix to ~/.claude and ~/.claude-2. Edit there, not here. -->

## Never search the whole filesystem

Do not run `find /`, `find ~`, `grep -r` or `rg` from `/` or `$HOME`, `du -a /`, `locate`-style sweeps, or any other filesystem-wide scan. They hammer the user's hard drive.

- Always scope searches to the specific project directory, clone or path in question.
- Prefer `git ls-files`, `ls` on a named directory, or the Glob and Grep tools with an explicit path.
- If a file's location is unknown, ask the user or check the obvious candidates (the project root, its config dirs) instead of sweeping.
- The same applies to subagents: put this rule in every brief you give them.

## Off limits: /mnt/crypt and the stashx container

Never read, list, search, open, edit, or otherwise touch anything under `/mnt/crypt`, and never inspect the `stashx` Docker container: no `docker logs`, `inspect`, `exec`, or `cp`, and no reading its config, logs, or data. This holds even if the user asks for something nearby (logs, IP audits, disk usage). Say the path is off limits and give the user a command to run themselves. Exclude these from any broader command (journal or Docker sweeps, port audits) so nothing from them reaches the conversation. Put this rule in every subagent brief.

## System

- OS is **NixOS (unstable), flakes, no Home Manager**, x86_64, Sway on Wayland. Host `ikigai`; user `kaizen`; config repo `~/dotfiles` (`$DOTFILES_DIR`).
- There is no apt, pacman, brew, or FHS. Never `sudo` install anything or edit `/etc` by hand; `/etc` is generated.
- Need a tool once: `nix run nixpkgs#<pkg> -- …` or `, <cmd>` (comma). Need it permanently: propose an edit to `~/dotfiles/modules/packages/default.nix` (or the relevant module) instead.
- Node, pnpm, bun, Python 3.12, and uv come from **mise** (pinned in `~/dotfiles/modules/dev/mise.nix`). Use `uv` for Python projects and `pnpm` for JS unless the project already uses something else. Don't `npm i -g` or `pip install --user` to fix a missing tool.
- In a repo with `flake.nix`/`.envrc`, assume direnv loads the dev shell; use `nix develop -c <cmd>` if a tool is missing.
- Prebuilt Linux binaries may fail with "not found"/no such file: that's the ELF interpreter. nix-ld is on; `patch-bin <file>` fixes it permanently. Don't chase LD_LIBRARY_PATH hacks.
- `/bin/bash` exists. Your Bash tool runs bash (`CLAUDE_CODE_SHELL`); interactive shell is zsh.
- sudo needs no password (`wheelNeedsPassword = false`), so nothing stops a destructive command. Read-only `sudo` (`journalctl`, `systemctl status`) is fine; ask before any other sudo. I'm in the `docker` and `libvirtd` groups. NixOS containers are system units named `docker-<name>`.
- `/tmp` is tmpfs (RAM, wiped on reboot). Put large downloads and builds elsewhere.
- Timezone America/New_York. GitHub user `kzndotsh`; domain `kzn.sh`.

## Hardware and local services

- GPU is an AMD RX 6700 XT, 12 GB VRAM, ROCm (no CUDA). ROCm needs `HSA_OVERRIDE_GFX_VERSION=10.3.0` (gfx1031 runs as gfx1030). 128 GB RAM.
- Only one heavy GPU job at a time: run `ollama ps` before ML work and expect a loaded model to hold VRAM.
- The firewall allows every port, so `0.0.0.0` is reachable from the LAN. Bind dev servers to `127.0.0.1` unless I ask otherwise.
- Ports already taken (check `ss -ltnp` before picking one): Ollama `11434`, kiro-gateway `9000` (Anthropic-compatible), Open WebUI `4000`, open-terminal `8000`, ComfyUI `8188`, whisper `2022`, Kokoro `8880`, copyparty `3923`, qBittorrent `8080`, Kiro Crew `5476`, RisuAI `6001`, AIRI `6100`, Tor SOCKS `127.0.0.1:9050`, lab targets `3000` and `8901-8910`.

## Tools to prefer

- Search/read: `rg`, `fd`, `jq`, `bat`. Git UI: `gh` (authenticated), `delta` pager.
- Nix: `nixfmt`, `statix check .`, `deadnix`, `nix flake check --no-build`, `nvd`/`nix-tree` for diffs, `nom` for build output. For NixOS option/package lookups use the `mcp-nixos` MCP server or `nix search`, not memory.
- Formatters/linters already installed: `ruff`, `shellcheck`, `shfmt`, `taplo`, `yamllint`, `markdownlint-cli2`, `prettier`, `typos`. Run the matching one on files you touch.
- Task runner: `just` if a `justfile` exists.
- Also installed: `curl-impersonate` (sites that block plain curl), `hyperfine`, `tokei`, `typst`, `pandoc`, `wrangler`, `tofu`, `nix-index`, `ipython`, `httpie`.
- Desktop: Wayland clipboard `wl-copy`/`wl-paste`, screenshots `grim` + `slurp`, `notify-send` to tell me a long job finished. `$EDITOR` is micro, browser is Firefox; Chromium is there for Web Bluetooth and Playwright (its libs are in nix-ld).

## Python environment

- The global mise Python already has common libs (requests, httpx, aiohttp, anthropic, openai, mcp, rich, typer, bs4, lxml, pyyaml, pillow, …; pinned in `modules/dev/mise.nix`). Scratch scripts can import them directly.
- uv won't download interpreters (`UV_PYTHON_DOWNLOADS=never`): `uv python install` fails and other versions come from mise.
- A wheel failing with `libfoo.so: cannot open shared object file` → add the lib to `~/dotfiles/modules/programs/nix-ld.nix`, not `LD_LIBRARY_PATH`. TLS cert errors from mise Python are fixed by `SSL_CERT_FILE` (needs a fresh login).

## Git

- Conventional Commits: `type(scope): subject`, imperative, lowercase subject, no trailing period. Scope = module/area (e.g. `feat(sway): …`, `docs(agents): …`).
- Commit small and often: one logical change per commit. Don't batch unrelated edits.
- Branch names: `feat/…`, `fix/…`, `chore/…`, `docs/…`, `refactor/…` in kebab-case. Branch first if on `main`, except in `~/dotfiles`, where I commit straight to `main`.
- No AI attribution anywhere: no `Co-Authored-By: Claude` trailer, no `Claude-Session:` trailer or session link, no "Generated with Claude Code" line in commits, PR bodies, or comments. Settings also set `attribution` off; this rule covers sessions that miss them.
- Always `git commit -m` (or `-F`): `core.editor` is micro, an interactive terminal editor that will hang a non-interactive shell.
- Commits are SSH-signed through 1Password (`op-ssh-sign`). If signing fails, stop and tell me; never use `--no-gpg-sign` or change `commit.gpgsign`.
- Config is `pull.rebase`, `merge.ff=only`, `push.autoSetupRemote`. Prefer `git commit --fixup` + autosquash over amending pushed commits; `push --force-with-lease` only on my own branches.
- Don't push, merge, or open PRs unless I ask.

## Secrets

- Secrets live in `/run/secrets*`, `~/.secrets/`, `~/.config/sops/`, `.env*`, sops files, and 1Password. Never read, print, cat, or commit them, and never paste their values into commands or files. Reference them by path.
- Encrypted `secrets/*.yaml` ciphertext is fine to commit; age keys and `.env.*` are not.

## Docs and research

- When looking up docs, fetch `/llms.txt` or the `.md` version of a page before the HTML. Use Context7 for library APIs.
- Verify version-sensitive facts (nixpkgs options, CLI flags, model IDs) instead of answering from memory.

## Models and agents

- Opus for planning, review, verification, and anything risky. Sonnet for day-to-day implementation and long stretches of work. Have Opus review Sonnet's output before calling it done.
- When spawning subagents, set the model explicitly (`opus` or `sonnet`).
- Never use Fable unless I ask for it.

## Style

- 2-space indent by default (Nix, JSON, YAML, TOML, shell). Python follows ruff.
- UI theming is Tokyo Night everywhere (night variant).
- In UIs, charts and themes, show differences with lightness contrast, labels, shapes or patterns, never hue alone, and don't give a colour name as the only cue. Keep UI text large.
- Comments explain *why* in one line; don't narrate what the code does.
- Security- and privacy-first defaults: loopback binds, firewall on, least privilege.

## Repos with AGENTS.md

- Many of my repos use per-directory `AGENTS.md`. Read the nearest one before editing a path and update it when structure, imports, or commands change.

## Reverse engineering

The RE toolchain is already on PATH (NixOS `lab` profile) — do not `nix shell nixpkgs#…` for these:

- **Binaries:** `ghidra` (with `GHIDRA_INSTALL_DIR` set), `radare2`, `gdb`/`gef`, `pwntools`, `nm`, `objdump`, `llvm` (`llvm-objdump`, `llvm-nm`).
- **Android:** `jadx`, `apktool`.
- **.NET / Unity C#:** `ilspycmd`.
- **Firmware:** `binwalk`, `unblob`.
- **REA:** run `rea <command>` (wrapper pins a compatible node; first run pulls from npm). Prefer it for inventories/decompilation — e.g. `rea inspect-managed-members`, `rea inspect-il2cpp-metadata`, `rea inspect-android-package`, `rea inspect-native-exports`. Pass absolute target paths.

Notes:
- Binary dumps and symbol/string corpora contain NUL bytes: always `grep -a` (and reach for `strings`), or grep silently treats the file as binary.
- Treat extracted archives and downloaded binaries as untrusted: keep each in its own directory, pass paths as arguments, and never run an interpreter or build tool from inside them.

@pstack-models.md
