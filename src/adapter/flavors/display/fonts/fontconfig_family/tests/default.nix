{ cymenixos }:
let
  fontconfig_family =
    cymenixos.tree.families."flavors/display/fonts/fontconfig_family";
in
[
  {
    name = "a preference prefers its family for its generic family";
    outcome = fontconfig_family.preference "Iosevka Nerd Font" "monospace";
    expectation = ''
      <alias binding="same">
        <family>monospace</family>
        <prefer><family>Iosevka Nerd Font</family></prefer>
      </alias>
    '';
  }
]
