{
  core,
  ports,
  packages,
  ...
}:
core.appearance.font_adapter {
  port = ports.flavors.appearance.fonts.symbols;
  name = "noto_color_emoji";
  family = "Noto Color Emoji";
  package = packages.noto-fonts-color-emoji;
}
