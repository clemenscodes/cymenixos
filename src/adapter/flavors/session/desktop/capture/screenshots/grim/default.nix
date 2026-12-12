{ cymenixos, ... }:
let
  inherit (packages)
    coreutils
    grim
    imagemagick
    slurp
    wl-clipboard
    writeShellApplication
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (ports.flavors.session) desktop;
  area_program =
    directory:
    writeShellApplication {
      name = "screenshot";
      runtimeInputs = [
        grim
        slurp
        imagemagick
        coreutils
        wl-clipboard
      ];
      text = ''
        geometry=$(slurp) || exit 0
        file="$HOME/${directory}/$(date +%s).png"
        grim -g "$geometry" - | convert - -shave 1x1 PNG:- \
          | tee "$file" | wl-copy
      '';
    };
  display_program =
    directory:
    writeShellApplication {
      name = "fullscreenshot";
      runtimeInputs = [
        grim
        coreutils
      ];
      text = ''
        grim "$HOME/${directory}/$(date +%s).png"
      '';
    };
  key_bindings = [
    {
      chord = {
        modifiers = [ "SUPER" ];
        key = "S";
      };
      command = "screenshot";
    }
    {
      chord = {
        modifiers = [
          "SUPER"
          "SHIFT"
        ];
        key = "D";
      };
      command = "fullscreenshot";
    }
  ];
in
adapter {
  port = desktop.capture.screenshots;
  name = "grim";
  receivers = [
    desktop
    ports.preferences
  ];
  implementation =
    { dependencies, ... }:
    let
      inherit (dependencies) directories;
      directory = directories.paths.screenshots;
      area_screenshot = area_program directory;
      display_screenshot = display_program directory;
      programs = [
        grim
        slurp
        wl-clipboard
        area_screenshot
        display_screenshot
      ];
    in
    {
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences { inherit programs; })
      ];
    };
}
