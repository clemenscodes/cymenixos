{
  stdenvNoCC,
  source,
  theme_file,
  commands_file,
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
    cp "${commands_file}" "$out/Commands.qml"
    cp "${widgets_file}" "$out/Widgets.qml"
    cp "${settings_file}" "$out/Settings.qml"
  '';
}
