# `nix run .#desktop-install`: wipe the Samsung 970 and install this flake from a NixOS USB stick.
# Every question and check comes before the wipe, so a missing key or typo costs nothing.
{ pkgs, self, identity }:
let
  inherit (pkgs) lib;
  inherit (self.nixosConfigurations.ikigai) config;
  inherit (identity) username home;
  disk = config.disko.devices.disk.main.device;
  user = config.users.users.${username};
in
pkgs.writeShellApplication {
  name = "desktop-install";
  runtimeInputs = with pkgs; [ _1password-cli coreutils git gnugrep mkpasswd nixos-enter nixos-install sops util-linux ];
  text = ''
    DISK=${lib.escapeShellArg disk}
    KEY_ITEM="sops ikigai host age key" # 1Password document title
    KEY_FILE=""
    SYSTEM=()

    usage() {
      echo "Usage: desktop-install [--key-file FILE] [--system STORE_PATH]"
      echo "  --key-file  use this copy of the PC's age key instead of asking 1Password"
      echo "  --system    install an already built system instead of building the flake"
    }
    die() { echo "STOP: $*" >&2; exit 1; }
    ask_twice() { # prompt, variable
      local a b
      while :; do
        read -rsp "$1: " a; echo
        read -rsp "$1 again: " b; echo
        [[ -n "$a" && "$a" == "$b" ]] && break
        echo "Those did not match (or were empty). Try again."
      done
      printf -v "$2" '%s' "$a"
    }

    while (($#)); do
      case "$1" in
        --key-file) KEY_FILE="$(realpath "$2")"; shift 2 ;;
        --system) SYSTEM=(--system "$2"); shift 2 ;;
        -h | --help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
      esac
    done

    echo "1/6 Check this machine"
    [[ $EUID -eq 0 ]] || die "run this with sudo, from the NixOS USB stick"
    [[ -d /sys/firmware/efi ]] || die "not booted in UEFI mode. Pick the UEFI entry for the USB stick in the boot menu."
    [[ -b "$DISK" ]] || die "the Samsung 970 is not connected ($DISK)"
    # Covers running this on the installed PC by mistake: its root lives on this disk.
    [[ -z "$(lsblk -nro MOUNTPOINTS "$DISK" | tr -d '[:space:]')" ]] || die "that disk is in use. Boot from the USB stick first."
    ! mountpoint -q /mnt || die "something is mounted on /mnt. Unmount it first."
    [[ "$(findmnt -no FSTYPE -T /dev/shm)" == tmpfs ]] || die "/dev/shm is not in RAM"

    # mktemp makes this directory root-only. The umask stays default: the new system's folders inherit it.
    W="$(mktemp -d /dev/shm/desktop-install.XXXXXX)"
    trap 'rm -rf -- "''${W:?}"' EXIT

    echo "2/6 Get this PC's secrets key"
    if [[ -n "$KEY_FILE" ]]; then
      cp "$KEY_FILE" "$W/key.txt"
    else
      echo "Sign in to 1Password. You need your email, Secret Key and account password."
      eval "$(op account add --signin)"
      op document get "$KEY_ITEM" >"$W/key.txt"
    fi
    SOPS_AGE_KEY_FILE="$W/key.txt" XDG_CONFIG_HOME=/nonexistent \
      sops decrypt ${self}/secrets/desktop.yaml >/dev/null 2>&1 </dev/null || die "that key does not open secrets/desktop.yaml"
    echo "  ok: the key opens your secrets"

    echo "3/6 Choose the login password for ${username}"
    ask_twice "Login password" LOGIN
    HASH="$(printf '%s' "$LOGIN" | mkpasswd -m yescrypt -s)"
    unset LOGIN

    echo "4/6 Erase the disk"
    lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE "$DISK"
    echo
    echo "EVERYTHING on this disk will be deleted. This cannot be undone. Other disks are not touched."
    read -rp "Type ERASE to continue: " answer
    [[ "$answer" == ERASE ]] || die "nothing was changed"
    echo "Next, choose the disk passphrase. You type it every time the PC starts."
    ${config.system.build.destroyFormatMount}/bin/disko-destroy-format-mount --yes-wipe-all-disks
    if ! mountpoint -q /mnt || ! mountpoint -q /mnt/boot; then die "the new disk did not mount"; fi

    echo "5/6 Install NixOS (downloads about 70 GB)"
    # Has to exist before the first activation, which decrypts /run/secrets.
    install -D -m 600 "$W/key.txt" /mnt${config.sops.age.keyFile}
    if ((''${#SYSTEM[@]} == 0)); then
      export NIX_CONFIG="experimental-features = nix-command flakes
    extra-substituters = ${toString config.nix.settings.substituters}
    extra-trusted-public-keys = ${toString config.nix.settings.trusted-public-keys}"
      SYSTEM=(--flake "${self}#ikigai")
    fi
    nixos-install --root /mnt "''${SYSTEM[@]}" --no-root-passwd --no-channel-copy </dev/null
    printf '%s:%s\n' ${username} "$HASH" | nixos-enter --root /mnt -c 'chpasswd -e'

    echo "6/6 Put the dotfiles in place"
    DEST="/mnt${identity.dotfilesDir}"
    if [[ -e "$DEST" ]]; then
      echo "  already there"
    elif git clone -q https://github.com/${identity.gitUsername}/dotfiles.git "$DEST" </dev/null; then
      git -C "$DEST" remote set-url origin git@github.com:${identity.gitUsername}/dotfiles.git
      chown -R ${toString user.uid}:${toString config.users.groups.${user.group}.gid} "$DEST"
      chmod -R u+rwX,go+rX "$DEST"
    else
      echo "  could not clone. After you log in: git clone git@github.com:${identity.gitUsername}/dotfiles.git"
    fi

    echo
    echo "DONE. Remove the USB stick and run: reboot"
    echo "Then copy your files back into ${home}."
  '';
}
