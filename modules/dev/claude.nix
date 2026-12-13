# Claude Code global memory (claude/global.md + claude/rules/) — ~/.claude{,-2}/CLAUDE.md + rules/ as real files (desktop only).
# Real files, not symlinks: Cowork desktop sessions skip a symlinked ~/.claude/CLAUDE.md and rules that point outside the workdir.
# Activation script, not tmpfiles f+: tmpfiles fails ("File name too long") on arguments this long; C+ never overwrites.
# settings.json is left alone (Claude Code writes to it); merge ./claude/settings.snippet.json by hand.
{ lib, config, ... }:
let
  inherit (config.my) home username;

  src = ./claude;
  ruleFiles = lib.attrNames (
    lib.filterAttrs (n: t: t == "regular" && lib.hasSuffix ".md" n) (builtins.readDir "${src}/rules")
  );

  # `claude` uses ~/.claude, the `claude2` alias / claude-desktop2 use ~/.claude-2.
  configDirs = [
    "${home}/.claude"
    "${home}/.claude-2"
  ];

  inst = "install -o ${username} -g users";
  installFor = dir: ''
    ${inst} -d -m 0700 ${dir}
    ${inst} -d -m 0755 ${dir}/rules
    ${inst} -m 0644 ${src}/global.md ${dir}/CLAUDE.md
    ${inst} -m 0644 ${src}/pstack-models.md ${dir}/pstack-models.md
    ${lib.concatMapStrings (f: "${inst} -m 0644 ${src}/rules/${f} ${dir}/rules/${f}\n") ruleFiles}
  '';
in
{
  system.activationScripts.claudeMemory = {
    deps = [ "users" ];
    text = lib.concatMapStrings installFor configDirs;
  };
}
