# Claude Code global memory (claude/global.md + claude/rules/) — ~/.claude{,-2}/CLAUDE.md + rules/ as real files (desktop only).
# Real files, not symlinks: Cowork desktop sessions skip a symlinked ~/.claude/CLAUDE.md and rules that point outside the workdir.
# Activation script, not tmpfiles f+: tmpfiles fails ("File name too long") on arguments this long; C+ never overwrites.
# settings.json stays Claude Code's (merge ./claude/settings.snippet.json by hand); only claudeMdExcludes and the sound hooks are merged in here.
{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (config.my) home username;

  src = ./claude;
  ruleFiles = lib.attrNames (
    lib.filterAttrs (n: t: t == "regular" && lib.hasSuffix ".md" n) (builtins.readDir "${src}/rules")
  );

  # Sessions under $HOME walk up to ~ and load ~/.claude/CLAUDE.md, ~/.claude/rules/ and ~/AGENTS.md as *project*
  # instructions, so a ~/.claude-2 session would read the global file twice.
  sharedExcludes = [
    "${home}/AGENTS.md"
    "${home}/.claude/AGENTS.md"
  ];

  # `claude` uses ~/.claude, the `claude2` alias / claude-desktop2 use ~/.claude-2.
  configDirs = {
    "${home}/.claude" = sharedExcludes;
    # Never exclude a dir's own CLAUDE.md: it is that session's user memory.
    "${home}/.claude-2" = sharedExcludes ++ [
      "${home}/.claude/CLAUDE.md"
      "${home}/.claude/rules/**"
    ];
  };

  soundFiles = lib.attrNames (builtins.readDir "${src}/sounds");

  soundHook = dir: file: {
    type = "command";
    command = "pw-play ${dir}/sounds/${file}";
    async = true;
    timeout = 10;
  };

  soundHooks = dir: {
    Stop = [
      {
        hooks = [
          (
            soundHook dir "wood-tap.wav"
            // {
              # Stop also fires while background agents run. Shells are left out: a dev server would mute it for good.
              command = "jq -e 'any(.background_tasks[]?; .type | IN(\"subagent\", \"workflow\", \"teammate\", \"cloud session\"))' >/dev/null 2>&1 || pw-play ${dir}/sounds/wood-tap.wav";
            }
          )
        ];
      }
    ];
    Notification = [
      {
        # No idle_prompt: it would chime again a minute after Stop.
        matcher = "permission_prompt|elicitation_dialog|elicitation_url_dialog|agent_needs_input";
        hooks = [ (soundHook dir "soft-needs-you.wav") ];
      }
    ];
  };

  inst = "install -o ${username} -g users";
  jq = lib.getExe pkgs.jq;

  # Replaces only hooks that play from our sounds dir, so hooks added by hand survive.
  mergeSettings = pkgs.writeText "claude-merge-settings.jq" ''
    def ours: any(.hooks[]?; (.command // "") | contains($sounds));
    .claudeMdExcludes = ((.claudeMdExcludes // []) + $excludes | unique)
    | reduce ($hooks | to_entries[]) as $e (.;
        .hooks[$e.key] = ((.hooks[$e.key] // []) | map(select(ours | not))) + $e.value)
  '';

  mergeInto = dir: excludes: ''
    f=${dir}/settings.json
    if [ -f "$f" ]; then
      tmp=$(mktemp)
      if ${jq} --arg sounds ${lib.escapeShellArg "${dir}/sounds/"} \
        --argjson excludes ${lib.escapeShellArg (builtins.toJSON excludes)} \
        --argjson hooks ${lib.escapeShellArg (builtins.toJSON (soundHooks dir))} \
        -f ${mergeSettings} "$f" > "$tmp" \
        && ! ${jq} -e --slurp '.[0] == .[1]' "$f" "$tmp" > /dev/null; then
        ${inst} -m 0600 "$tmp" "$f"
      fi
      rm -f "$tmp"
    fi
  '';

  installFor = dir: excludes: ''
    ${inst} -d -m 0700 ${dir}
    ${inst} -d -m 0755 ${dir}/rules
    ${inst} -m 0644 ${src}/global.md ${dir}/CLAUDE.md
    ${inst} -m 0644 ${src}/pstack-models.md ${dir}/pstack-models.md
    ${lib.concatMapStrings (f: "${inst} -m 0644 ${src}/rules/${f} ${dir}/rules/${f}\n") ruleFiles}
    ${inst} -d -m 0755 ${dir}/sounds
    ${lib.concatMapStrings (f: "${inst} -m 0644 ${src}/sounds/${f} ${dir}/sounds/${f}\n") soundFiles}
    ${mergeInto dir excludes}
  '';
in
{
  system.activationScripts.claudeMemory = {
    deps = [ "users" ];
    text = lib.concatStrings (lib.mapAttrsToList installFor configDirs);
  };
}
