{ pkgs, ... }:
{
  # mise/uv prebuilt Python + compiled wheels (numpy, etc.) need nix-ld on NixOS.
  # https://wiki.nixos.org/wiki/Python — keep desktop GUI libs too.
  programs.nix-ld.enable = true;

  # DO NOT set LD_LIBRARY_PATH system-wide here.
  #
  # The previous comment claimed it was "safe: Nix-built packages resolve via
  # their own embedded RPATH." That is wrong: at runtime the dynamic linker
  # searches LD_LIBRARY_PATH BEFORE a binary's DT_RUNPATH (which modern Nix
  # emits). A global LD_LIBRARY_PATH pointing at /run/current-system/sw/share/
  # nix-ld/lib therefore SHADOWS the libraries that Nix-built binaries would
  # otherwise pick from their own store paths. When the two sides drift across
  # a partial system update — e.g. `pkgs.curl` built against glibc 2.42, while
  # the libcurl.so.4 in nix-ld's lib dir came from a newer nixpkgs linked to
  # glibc 2.43 — the binary dies at startup with `GLIBC_2.43 not found`. This
  # bit `curl` in a Kiro Crew session on 2026-11-16.
  #
  # nix-ld itself does NOT need LD_LIBRARY_PATH. It uses NIX_LD_LIBRARY_PATH,
  # which only unpatched foreign binaries invoked through the nix-ld loader
  # see; that path never touches Nix-built binaries. For the rare downloaded
  # binary that links the glibc symlink directly and needs the nix-ld lib dir,
  # set LD_LIBRARY_PATH in that tool's own wrapper or shellHook, or patch it
  # (see `patch-bin` in modules/shell/zsh.nix).

  # patchelf: permanently rewrite ELF interpreter + RPATH for downloaded binaries
  # so they don't need LD_LIBRARY_PATH at all. Use via the patch-bin shell
  # function in modules/shell/zsh.nix.
  environment.systemPackages = [ pkgs.patchelf ];

  programs.nix-ld.libraries = with pkgs; [
    # core runtime
    stdenv.cc.cc # libstdc++, libgcc_s, libgomp
    libcxx # libc++ (wheels built with clang, e.g. ten-vad)
    acl
    attr
    bzip2
    curl
    expat
    gmp
    icu
    libcap
    libffi
    libsodium
    libssh
    libxml2
    ncurses
    openssl
    readline
    sqlite
    systemd
    util-linux
    xz
    zlib
    zstd

    # audio
    alsa-lib
    libpulseaudio
    libsndfile
    portaudio

    # graphics / GUI (opencv, Qt/PySide, matplotlib, Electron-ish binaries)
    cairo
    dbus
    fontconfig
    freetype
    glib
    gtk3
    libdrm
    libGL
    libgbm
    libjpeg
    libpng
    libxkbcommon
    # Playwright's downloaded Chromium (atk, at-spi, cups) and WebKit (wayland, GTK helpers).
    atk
    at-spi2-atk
    at-spi2-core
    cups
    enchant
    hyphen
    libmanette
    libpsl
    libsecret
    libtasn1
    nghttp2
    wayland
    nspr
    nss
    pango
    vulkan-loader
    libx11
    libxcb
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxtst
  ];

  # Python's ctypes.util.find_library (sounddevice, soundfile, ...) can't see nix-ld's dir;
  # its gcc fallback searches LIBRARY_PATH. This one IS safe to leave global: LIBRARY_PATH
  # is consulted only at link time (ld, gcc), not by the runtime dynamic linker, so it
  # cannot shadow a running binary's libraries the way LD_LIBRARY_PATH did.
  environment.sessionVariables.LIBRARY_PATH = "/run/current-system/sw/share/nix-ld/lib"; # = NIX_LD_LIBRARY_PATH
}
