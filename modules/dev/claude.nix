# Claude Code global memory (claude/global.md + claude/rules/) — ~/.claude{,-2}/CLAUDE.md + rules/ as real files (desktop only).
# f+ not L+: Cowork desktop sessions skip a symlinked ~/.claude/CLAUDE.md and rules that point outside the workdir.
# settings.json is left alone (Claude Code writes to it); merge ./claude/settings.snippet.json by hand.
{ lib, config, ... }:
let
  inherit (config.my) home username;
  # tmpfiles `f` arguments take C escapes and %-specifiers, one line per rule (dev/git.nix helper + `%%`).
  tmpfilesText = s: builtins.replaceStrings [ "\\" "\n" "\t" "%" ] [ "\\\\" "\\n" "\\t" "%%" ] s;

  src = ./claude;
  ruleFiles = lib.attrNames (
    lib.filterAttrs (n: t: t == "regular" && lib.hasSuffix ".md" n) (builtins.readDir "${src}/rules")
  );

  # `claude` uses ~/.claude, the `claude2` alias / claude-desktop2 use ~/.claude-2.
  configDirs = [
    "${home}/.claude"
    "${home}/.claude-2"
  ];

  rulesFor =
    dir:
    [
      "d ${dir} 0700 ${username} users -"
      "d ${dir}/rules 0755 ${username} users -"
      "f+ ${dir}/CLAUDE.md 0644 ${username} users - ${tmpfilesText (builtins.readFile "${src}/global.md")}"
    ]
    ++ map (
      f:
      "f+ ${dir}/rules/${f} 0644 ${username} users - ${tmpfilesText (builtins.readFile "${src}/rules/${f}")}"
    ) ruleFiles;
in
{
  systemd.tmpfiles.rules = lib.concatMap rulesFor configDirs;
}
