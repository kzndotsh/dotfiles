# OpenAI Codex CLI (dev.codex): package, /etc/codex/config.toml defaults, ~/.codex/AGENTS.md.
# Defaults go in the system layer (/etc/codex/config.toml) so ~/.codex/config.toml stays writable
# for Codex itself (project trust, `codex mcp add`, /model); user values override system ones.
# AGENTS.md is built from claude/global.md + claude/rules/ so both agents follow one rulebook.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dev.codex;
  inherit (config.my) home username;
  toml = pkgs.formats.toml { };
  agentPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  claudeSrc = ./claude;
  ruleFiles = lib.attrNames (
    lib.filterAttrs (n: t: t == "regular" && lib.hasSuffix ".md" n) (
      builtins.readDir "${claudeSrc}/rules"
    )
  );

  # Drop the Claude-only bits (model routing, pstack import); rules lose their `paths:` frontmatter
  # because Codex has no path-scoped rules, so each gets a heading naming the files it covers.
  agentsMd = pkgs.runCommand "codex-agents.md" { } ''
    awk '
      /^<!-- Deployed from/ { print "<!-- Built from ~/dotfiles/modules/dev/claude/ by codex.nix. Edit there, not here. -->"; next }
      /^@/ { next }
      /^## / { skip = ($0 == "## Models and agents") }
      !skip
    ' ${claudeSrc}/global.md > $out
    ${lib.concatMapStrings (f: ''
      awk '
        NR == 1 && /^---$/ { fm = 1; next }
        fm && /^---$/ { fm = 0; next }
        fm { if (match($0, /"[^"]+"/)) globs = globs (globs ? ", " : "") substr($0, RSTART + 1, RLENGTH - 2); next }
        /^# / && !done { printf "\n## %s (applies to %s)\n", substr($0, 3), globs; done = 1; next }
        { print }
      ' ${claudeSrc}/rules/${f} >> $out
    '') ruleFiles}
  '';

  # Desktop toast on `agent-turn-complete`; Codex passes the event JSON as $1.
  notify = pkgs.writeShellApplication {
    name = "codex-notify";
    runtimeInputs = [
      pkgs.jq
      pkgs.libnotify
    ];
    text = ''
      [ "$(jq -r '.type' <<<"$1")" = agent-turn-complete ] || exit 0
      msg=$(jq -r '."last-assistant-message" // "Turn complete" | .[0:200]' <<<"$1")
      notify-send --app-name=Codex "Codex finished" "$msg"
    '';
  };

  # Key read at runtime so it never lands in the store.
  braveMcp = pkgs.writeShellScript "codex-mcp-brave" ''
    key=${home}/.secrets/brave-api-key
    [ -r "$key" ] || { echo "codex-mcp-brave: $key missing" >&2; exit 1; }
    BRAVE_API_KEY="$(<"$key")" exec npx -y @brave/brave-search-mcp-server
  '';

  # Same Electron keyring fallback as claude-desktop under Sway; drop the http(s) handlers so
  # the app never offers itself as the web browser.
  chatgpt = pkgs.symlinkJoin {
    name = "chatgpt";
    paths = [ agentPkgs.chatgpt ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/chatgpt --add-flags "--password-store=gnome-libsecret"
      # Upstream `share` is a symlink into the unwrapped output; rebuild it as writable dirs.
      share=$(readlink -f ${agentPkgs.chatgpt}/share)
      rm -rf $out/share
      cp -rs --no-preserve=mode "$share" $out/share
      rm $out/share/applications/chatgpt.desktop
      sed 's#x-scheme-handler/http;x-scheme-handler/https;##' "$share/applications/chatgpt.desktop" \
        > $out/share/applications/chatgpt.desktop
    '';
  };

  settings = {
    approval_policy = "on-request";
    default_permissions = "nixos";
    permissions.nixos = {
      extends = ":workspace";
      filesystem = {
        # Linux pre-expands deny globs; bounded so big repos don't stall sandbox startup.
        glob_scan_max_depth = 4;
        ":workspace_roots" = {
          "." = "write";
          "**/.env*" = "deny";
        };
      }
      // lib.genAttrs cfg.sandbox.denyRead (_: "deny")
      // lib.genAttrs cfg.sandbox.writableRoots (_: "write");
      network.enabled = cfg.sandbox.network;
    };

    # Nix pins the version; `codex update` cannot replace a store path.
    check_for_update_on_startup = false;
    analytics.enabled = false;
    feedback.enabled = false;
    cli_auth_credentials_store = "auto";
    mcp_oauth_credentials_store = "auto";
    file_opener = "cursor";
    # `codex --oss` talks to the local Ollama (:11434).
    oss_provider = "ollama";
    # Root AGENTS.md here is large; repos with only CLAUDE.md still get read.
    project_doc_max_bytes = 65536;
    project_doc_fallback_filenames = [ "CLAUDE.md" ];
    tui.notifications = true;
    mcp_servers = cfg.mcpServers;
  }
  // lib.optionalAttrs cfg.notify.enable { notify = [ (lib.getExe notify) ]; }
  // lib.optionalAttrs (cfg.model != null) { inherit (cfg) model; };
in
{
  options.dev.codex = {
    enable = lib.mkEnableOption "OpenAI Codex CLI with Nix-managed defaults and global AGENTS.md";

    package = lib.mkOption {
      type = lib.types.package;
      default = agentPkgs.codex;
      defaultText = lib.literalExpression "inputs.llm-agents.packages.\${system}.codex";
      description = "Codex CLI package; llm-agents.nix tracks releases daily (nixpkgs `codex` lags).";
    };

    model = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Default model; null leaves Codex's own default.";
    };

    notify.enable = lib.mkEnableOption "notify-send toast when a Codex turn finishes" // {
      default = true;
    };

    sandbox = {
      network = lib.mkEnableOption "outbound network for sandboxed commands (nix-daemon builds still fetch)";
      denyRead = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "${home}/.secrets"
          "${home}/.config/sops"
          "/mnt/crypt"
        ];
        description = "Absolute paths sandboxed commands may not read.";
      };
      writableRoots = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "${home}/.cache/nix" ];
        description = "Extra writable paths beyond the workspace (nix eval cache).";
      };
    };

    mcpServers = lib.mkOption {
      inherit (toml) type;
      default = { };
      description = "Extra or overriding `[mcp_servers.<id>]` tables; set `<id>.enabled = false` to turn a default off.";
    };

    desktop.enable = lib.mkEnableOption "ChatGPT desktop app (ChatGPT + Codex, llm-agents.nix build)";
    acp.enable = lib.mkEnableOption "codex-acp, the Agent Client Protocol adapter for Zed and other ACP editors";
    accounts.enable = lib.mkEnableOption "codex-auth, a switcher between Codex logins";
  };

  config = lib.mkIf cfg.enable {
    # Codex uses the first bwrap on PATH; the bundled fallback needs unprivileged userns.
    environment.systemPackages = [
      cfg.package
      pkgs.bubblewrap
    ]
    ++ lib.optional cfg.desktop.enable chatgpt
    ++ lib.optional cfg.acp.enable agentPkgs.codex-acp
    ++ lib.optional cfg.accounts.enable agentPkgs.codex-auth;

    # Same user-scope servers Claude Code has registered (see modules/3d and modules/voice AGENTS.md).
    dev.codex.mcpServers = lib.mapAttrs (_: lib.mapAttrs (_: lib.mkDefault)) (
      {
        nixos.command = "mcp-nixos";
        rea = {
          command = "rea";
          args = [ "mcp" ];
          env.REA_JADX_MCP_JAR = "${home}/.local/share/rea/android/jadx-headless-mcp-0.7.1-all.jar";
          startup_timeout_sec = 60;
        };
        context7.url = "https://mcp.context7.com/mcp";
        arxiv = {
          command = "uvx";
          args = [ "arxiv-mcp-server" ];
          startup_timeout_sec = 60;
        };
        brave-search = {
          command = "${braveMcp}";
          startup_timeout_sec = 60;
        };
        # OAuth: run `codex mcp login kaggle` once, then enable.
        kaggle = {
          url = "https://www.kaggle.com/mcp";
          enabled = false;
        };
      }
      // lib.optionalAttrs (config.threeD.blender.mcp.enable or false) {
        blender.command = "blender-mcp";
      }
      // lib.optionalAttrs (config.voice.enable or false) {
        voicemode.command = "voicemode";
      }
    );

    environment.etc."codex/config.toml".source = toml.generate "codex-config.toml" settings;

    system.activationScripts.codexHome = {
      deps = [ "users" ];
      text = ''
        install -o ${username} -g users -d -m 0700 ${home}/.codex
        install -o ${username} -g users -m 0644 ${agentsMd} ${home}/.codex/AGENTS.md
      '';
    };
  };
}
