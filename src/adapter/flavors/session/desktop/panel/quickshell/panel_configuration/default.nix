{
  stdenvNoCC,
  source,
  theme_file,
  power_menu_file,
  widgets_file,
  settings_file,
}:
stdenvNoCC.mkDerivation {
  name = "cymenix";
  src = source;
  dontBuild = true;
  installPhase = ''
    cp --recursive . "$out"
    chmod --recursive u+w "$out"
    cp "${theme_file}" "$out/Theme.qml"
    cp "${power_menu_file}" "$out/PowerMenu.qml"
    cp "${widgets_file}" "$out/Widgets.qml"
    cp "${settings_file}" "$out/Settings.qml"
  '';
}
