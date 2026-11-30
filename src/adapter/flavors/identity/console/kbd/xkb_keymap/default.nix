{
  ckbcomp,
  stdenvNoCC,
  layout,
}:
stdenvNoCC.mkDerivation {
  name = "xkb-console-keymap";
  nativeBuildInputs = [ ckbcomp ];
  inherit layout;
  preferLocalBuild = true;
  buildCommand = ''
    ckbcomp -model pc104 -layout "$layout" -option terminate:ctrl_alt_bksp \
      -variant "" > "$out"
  '';
}
