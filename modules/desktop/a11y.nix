# Accessibility bus for screen readers, magnifiers, and select-to-speak tools.
# With it off, nixpkgs exports NO_AT_BRIDGE=1 and GTK_A11Y=none session-wide, hiding every app from AT-SPI.
_: {
  services.gnome.at-spi2-core.enable = true;
}
