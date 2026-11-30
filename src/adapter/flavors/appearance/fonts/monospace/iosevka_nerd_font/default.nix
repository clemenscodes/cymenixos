{
  core,
  ports,
  packages,
  ...
}:
core.appearance.font_adapter {
  port = ports.flavors.appearance.fonts.monospace;
  name = "iosevka_nerd_font";
  family = "Iosevka Nerd Font Mono";
  package = packages.nerd-fonts.iosevka;
}
