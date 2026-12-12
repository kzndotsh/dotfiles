# kiro-gateway — Anthropic/OpenAI-compatible proxy to Kiro (Amazon Q / CodeWhisperer).
# Always-on on 127.0.0.1:9000 (upstream listens on 0.0.0.0:8000 by default).
# https://github.com/jwadow/kiro-gateway
#
# Auth: PROXY_API_KEY in ~/.secrets/ai.env (KIRO_GATEWAY_API_KEY is a local alias).
# Credentials: ACCOUNT_SYSTEM=true stores ~/.config/kiro-gateway/credentials.json
# instead of a cwd-relative file that could land in the repo.
# kiro-cli DB path comes from ai.env (KIRO_CLI_DB_FILE).
{ pkgs, inputs, self, config, ... }:
let
  dataDir = "${config.my.home}/.config/kiro-gateway";
  aiEnvFile = "${config.my.secretsDir}/ai.env";
  # One-line key for OpenCode {file:…} (session does not source ai.env).
  proxyKeyFile = "${config.my.secretsDir}/kiro-proxy-api-key";

  kiroGatewayPkg = import (self + /packages/kiro-gateway) {
    inherit (pkgs) lib python3 runCommand writeShellApplication;
    kiroGatewaySrc = inputs.kiro-gateway;
  };

  kiroGatewayStart = pkgs.writeShellScript "kiro-gateway-start" ''
    set -a
    if [ -f ${aiEnvFile} ]; then . ${aiEnvFile}; fi
    set +a

    if [ -z "''${PROXY_API_KEY:-}" ] && [ -z "''${KIRO_GATEWAY_API_KEY:-}" ]; then
      echo "kiro-gateway: set PROXY_API_KEY or KIRO_GATEWAY_API_KEY in ${aiEnvFile}" >&2
      exit 1
    fi
    export PROXY_API_KEY="''${PROXY_API_KEY:-$KIRO_GATEWAY_API_KEY}"
    umask 077
    printf '%s' "''${PROXY_API_KEY}" > ${proxyKeyFile}
    export ACCOUNTS_CONFIG_FILE="''${ACCOUNTS_CONFIG_FILE:-${dataDir}/credentials.json}"
    export ACCOUNTS_STATE_FILE="''${ACCOUNTS_STATE_FILE:-${dataDir}/state.json}"
    export ACCOUNT_SYSTEM="''${ACCOUNT_SYSTEM:-true}"

    exec ${kiroGatewayPkg}/bin/kiro-gateway --port 9000 --host 127.0.0.1
  '';
in
{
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
        EnvironmentFile = [ "-${aiEnvFile}" ];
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
      "d ${config.my.secretsDir}/cloudflared 0700 ${config.my.username} users -"
    ];

    # Named tunnel `kiro` → kiro.kzn.sh. Sync creds with `nix run .#vps-tunnels-sync`.
    user.services.cloudflared-kiro = {
      description = "Cloudflare Tunnel - kiro-gateway";
      after = [ "network-online.target" "kiro-gateway.service" ];
      wantedBy = [ "default.target" ];
      unitConfig.ConditionPathExists = "${config.my.secretsDir}/cloudflared/kiro.json";
      serviceConfig = {
        ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --no-autoupdate --credentials-file ${config.my.secretsDir}/cloudflared/kiro.json run --url http://127.0.0.1:9000 kiro";
        # cloudflared exits 0 on SIGTERM; on-failure left the tunnel down after a stray kill.
        Restart = "always";
        RestartSec = 5;
      };
    };
  };
}
