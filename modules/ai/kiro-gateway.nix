# kiro-gateway — Anthropic/OpenAI-compatible proxy to Kiro (Amazon Q / CodeWhisperer).
# Always-on on 127.0.0.1:9000 (upstream listens on 0.0.0.0:8000 by default).
# https://github.com/jwadow/kiro-gateway
#
# Auth: `ai.PROXY_API_KEY` in secrets/desktop.yaml.
# Credentials: ACCOUNT_SYSTEM=true stores ~/.config/kiro-gateway/credentials.json
# instead of a cwd-relative file that could land in the repo.
{ pkgs, inputs, self, config, lib, ... }:
let
  dataDir = "${config.my.home}/.config/kiro-gateway";
  tunnelCreds = config.sops.templates."cloudflared-kiro.json".path;
  # Everything the gateway reads from secrets/desktop.yaml (`ai` group).
  envVars = [
    "PROXY_API_KEY"
    "PROFILE_ARN"
    "KIRO_CLI_DB_FILE"
    "AUTO_TRIM_PAYLOAD"
    "TOOL_DESCRIPTION_MAX_LENGTH"
    "FAKE_REASONING_MAX_TOKENS"
    "FAKE_REASONING_BUDGET_CAP"
    "DEBUG_MODE"
    "DEBUG_DIR"
  ];

  kiroGatewayPkg = import (self + /packages/kiro-gateway) {
    inherit (pkgs) lib python3 runCommand writeShellApplication;
    kiroGatewaySrc = inputs.kiro-gateway;
  };

  kiroGatewayStart = pkgs.writeShellScript "kiro-gateway-start" ''
    if [ -z "''${PROXY_API_KEY:-}" ]; then
      echo "kiro-gateway: PROXY_API_KEY is empty; set ai.PROXY_API_KEY with: sops secrets/desktop.yaml" >&2
      exit 1
    fi
    umask 077
    export ACCOUNTS_CONFIG_FILE="''${ACCOUNTS_CONFIG_FILE:-${dataDir}/credentials.json}"
    export ACCOUNTS_STATE_FILE="''${ACCOUNTS_STATE_FILE:-${dataDir}/state.json}"
    export ACCOUNT_SYSTEM="''${ACCOUNT_SYSTEM:-true}"

    exec ${kiroGatewayPkg}/bin/kiro-gateway --port 9000 --host 127.0.0.1
  '';
in
{
  sops = {
    # OpenCode reads the proxy key as the desktop user.
    secrets = lib.genAttrs (map (v: "ai/${v}") envVars) (_: { }) // {
      "ai/PROXY_API_KEY".owner = config.my.username;
    };
    templates."kiro-gateway.env" = {
      content = lib.concatMapStrings (v: "${v}=${config.sops.placeholder."ai/${v}"}\n") envVars;
      restartUnits = [ "kiro-gateway.service" ];
    };
  };

  systemd = {
    services.kiro-gateway = {
      description = "kiro-gateway — Anthropic-compatible proxy (port 9000)";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      restartTriggers = [ kiroGatewayPkg ];
      # wait-online is off (boot/power.nix), so DNS can be down at start: the token refresh
      # then exits 3. Retry forever instead of landing in `failed` after 5 tries.
      startLimitIntervalSec = 0;
      serviceConfig = {
        Type = "simple";
        User = config.my.username;
        Group = "users";
        EnvironmentFile = config.sops.templates."kiro-gateway.env".path;
        ExecStart = kiroGatewayStart;
        Restart = "on-failure";
        RestartSec = 10;
        # Missing API key (1): retrying can't help, and it must not fail `nh os switch`.
        # Exit 3 (no account initialised, e.g. DNS not up yet) restarts; with no start
        # limit it sits in auto-restart rather than `failed`, so switch still succeeds.
        SuccessExitStatus = "1";
      };
    };

    tmpfiles.rules = [
      "d ${dataDir} 0700 ${config.my.username} users -"
    ];

    # Named tunnel `kiro` → kiro.kzn.sh. Sync creds with `nix run .#vps-tunnels-sync`.
    user.services.cloudflared-kiro = {
      description = "Cloudflare Tunnel - kiro-gateway";
      after = [ "network-online.target" "kiro-gateway.service" ];
      wantedBy = [ "default.target" ];
      unitConfig.ConditionPathExists = tunnelCreds;
      serviceConfig = {
        ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --no-autoupdate --credentials-file ${tunnelCreds} run --url http://127.0.0.1:9000 kiro";
        # cloudflared exits 0 on SIGTERM; on-failure left the tunnel down after a stray kill.
        Restart = "always";
        RestartSec = 5;
      };
    };
  };
}
