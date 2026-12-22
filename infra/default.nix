# Terranix source for the kzn.sh VPS. OpenTofu runs from infra/state/kzn/ with tokens in secrets/infra.env.
{ identity, lib, ... }:
{
  imports = [
    ./hetzner.nix
    ./cloudflare.nix
    ./workers.nix
  ]
  ++ lib.optionals ((identity.namedTunnels or { }) != { }) [ ./tunnels.nix ./access.nix ];

  terraform.required_providers = {
    hcloud = {
      source = "hetznercloud/hcloud";
      version = "~> 1.62";
    };
    cloudflare = {
      source  = "cloudflare/cloudflare";
      version = "~> 5.20";
    };
  };

  provider.hcloud = { };
  provider.cloudflare = { };
}
