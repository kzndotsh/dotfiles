{ pkgs, config, ... }:
let
  filesCred = config.sops.templates."cloudflared-files.json".path;
in
{
  sops = {
    secrets."copyparty/COPYPARTY_ACCOUNT" = { };
    templates."copyparty.env" = {
      owner = config.my.username;
      content = "COPYPARTY_ACCOUNT=${config.sops.placeholder."copyparty/COPYPARTY_ACCOUNT"}\n";
    };
  };

  systemd = {
    user.services.copyparty = {
      description = "Copyparty file server";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        # The Cloudflare tunnel exposes this port, so the account must have a real password.
        EnvironmentFile = config.sops.templates."copyparty.env".path;
        ExecStart = "${pkgs.copyparty}/bin/copyparty -a $COPYPARTY_ACCOUNT -v ${config.my.home}/Public::rw,${config.my.username} -e2dsa --qr -z";
        Restart = "on-failure";
      };
    };

    user.services.cloudflared-files = {
      description = "Cloudflare Tunnel - files";
      after = [ "copyparty.service" ];
      wantedBy = [ "default.target" ];
      unitConfig.ConditionPathExists = filesCred;
      serviceConfig = {
        ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --no-autoupdate --credentials-file ${filesCred} run --url http://127.0.0.1:3923 files";
        # cloudflared exits 0 on SIGTERM; on-failure left the tunnel down after a stray kill.
        Restart = "always";
        RestartSec = 5;
      };
    };
  };
}
