{ platform }:
let
  inherit (platform) font_configuration;
in
[
  {
    name = "a preference prefers its family for its generic family";
    outcome = font_configuration.preference "Iosevka Nerd Font" "monospace";
    expectation = ''
      <alias binding="same">
        <family>monospace</family>
        <prefer><family>Iosevka Nerd Font</family></prefer>
      </alias>
    '';
  }
]
