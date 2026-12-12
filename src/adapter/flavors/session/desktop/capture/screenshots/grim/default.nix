{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep toString;
  inherit (packages)
    coreutils
    imagemagick
    lib
    wl-clipboard
    writeShellApplication
    ;
  inherit (lib)
    escapeShellArg
    escapeShellArgs
    getExe
    optional
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
  grim_name = "%Y%m%d_%Hh%Mm%Ss_grim";
  selection = structure "grim selection" {
    package = field type.derivation { default = packages.slurp; };
  };
  border = structure "grim border" {
    width = field type.integer { default = 0; };
  };
  file_path =
    {
      directory,
      file,
    }:
    let
      name = if file.name == null then grim_name else file.name;
      date_format = escapeShellArg "+${name}";
    in
    ''file="$HOME/${directory}/$(date ${date_format}).${file.format}"'';
  pipeline =
    {
      capture,
      trimming,
      copy,
    }:
    let
      storage =
        if copy == "clipboard_presence" then
          [
            ''tee "$file"''
            "wl-copy"
          ]
        else
          [ ];
      destination = if copy == "clipboard_presence" then "" else " > \"$file\"";
    in
    concatStringsSep " | " ([ capture ] ++ trimming ++ storage) + destination;
  screenshot_program =
    {
      name,
      inputs,
      lines,
    }:
    writeShellApplication {
      inherit name;
      runtimeInputs = [ coreutils ] ++ inputs;
      text = concatStringsSep "\n" lines + "\n";
    };
  selection_arguments = palette: [
    "-c"
    palette.border
    "-b"
    palette.overlay
  ];
  selection_command =
    slurp: theme:
    if theme == null then
      slurp
    else
      "${slurp} ${escapeShellArgs (selection_arguments theme.palette)}";
  binding = command: chord: { inherit chord command; };
  chord_bindings =
    chord: command: optional (chord != null) (binding command chord);
in
adapter {
  port = desktop.capture.screenshots;
  name = "grim";
  receivers = [
    desktop
    ports.preferences
  ];
  settings = structure "grim" {
    package = field type.derivation { default = packages.grim; };
    selection = field selection { default = { }; };
    border = field border { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) chords clipboard file;
      inherit (settings) package border;
      inherit (file) format;
      directory = dependencies.directories.paths.screenshots;
      grim = getExe package;
      slurp = getExe settings.selection.package;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      selection = selection_command slurp theme_concern.value;
      path_line = file_path { inherit directory file; };
      width = toString border.width;
      trimming = optional (
        border.width > 0
      ) "magick - -shave ${width}x${width} ${format}:-";
      trimming_inputs = optional (border.width > 0) imagemagick;
      clipboard_inputs = copy: optional (copy == "clipboard_presence") wl-clipboard;
      area_screenshot = screenshot_program {
        name = "screenshot";
        inputs = trimming_inputs ++ clipboard_inputs clipboard.area;
        lines = [
          "if ! geometry=$(${selection}); then exit 0; fi"
          path_line
          (pipeline {
            capture = ''${grim} -t ${format} -g "$geometry" -'';
            inherit trimming;
            copy = clipboard.area;
          })
        ];
      };
      display_screenshot = screenshot_program {
        name = "fullscreenshot";
        inputs = clipboard_inputs clipboard.display;
        lines = [
          path_line
          (pipeline {
            capture = "${grim} -t ${format} -";
            trimming = [ ];
            copy = clipboard.display;
          })
        ];
      };
      clipboard_programs = optional (
        clipboard.area == "clipboard_presence"
        || clipboard.display == "clipboard_presence"
      ) wl-clipboard;
      programs = [
        package
        settings.selection.package
      ]
      ++ clipboard_programs
      ++ [
        area_screenshot
        display_screenshot
      ];
      key_bindings =
        chord_bindings chords.area "screenshot"
        ++ chord_bindings chords.display "fullscreenshot";
    in
    {
      inherit (theme_concern) errors;
      contributions = [
        (contribution desktop { inherit key_bindings; })
        (contribution ports.preferences { inherit programs; })
      ];
    };
}
