# AGENTS.md — dev/claude

> Scope: `modules/dev/claude` — inherits [`../AGENTS.md`](../AGENTS.md).

Source for Claude Code global memory, deployed by [`../claude.nix`](../claude.nix) to `~/.claude/` and `~/.claude-2/`. [`../codex.nix`](../codex.nix) also builds `~/.codex/AGENTS.md` from `global.md` + `rules/` (drops `## Models and agents` and `@` imports), so keep both agents in mind when editing.

| File | Deployed as |
|------|-------------|
| `global.md` | `~/.claude*/CLAUDE.md` (named `global.md` so it is not loaded as a repo CLAUDE.md) |
| `pstack-models.md` | `~/.claude*/pstack-models.md` (imported by `global.md`; edit here, `/setup-pstack` changes are overwritten on switch) |
| `rules/*.md` | `~/.claude*/rules/` (every `.md` here is deployed, so `rules/` has no AGENTS.md) |
| `sounds/*.wav` | `~/.claude*/sounds/` (played by hooks through `pw-play`: `wood-tap` when Claude finishes and no background agent is still running, `soft-needs-you` when it waits for approval) |
| `settings.snippet.json` | not deployed; merge into `~/.claude*/settings.json` by hand |

`claude.nix` also merges `claudeMdExcludes` and the sound hooks (`Stop`, `Notification`) into each dir's `settings.json` on activation. It replaces only hooks that play from `~/.claude*/sounds/`, so change those in `claude.nix`; other hooks are left alone. Sessions under `$HOME` walk up to `~` and load `~/.claude/CLAUDE.md`, `~/.claude/rules/` and `~/AGENTS.md` as project instructions, so without the excludes a `~/.claude-2` session reads the global file twice. Don't put a copy of `global.md` at `~/AGENTS.md`; Codex's copy belongs at `~/.codex/AGENTS.md`.

Keep `global.md` under ~200 lines. Path-scoped rules use `paths:` frontmatter (globs relative to the session's working dir).
