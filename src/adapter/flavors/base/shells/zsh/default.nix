{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    lib
    nix-zsh-completions
    unixtools
    writeText
    ;
  inherit (lib) optionalString;
  inherit (structure) field;
  template =
    file: replacements:
    let
      placeholders = attrNames replacements;
      values = attrValues replacements;
      text = replaceStrings placeholders values (readFile file);
    in
    writeText (baseNameOf file) text;
  run_commands = template ./foreign_code/zshrc {
    "@hostname@" = "${unixtools.hostname}/bin/hostname";
    "@coreutils@" = "${coreutils}";
  };
in
adapter {
  port = ports.flavors.base.shells;
  name = "zsh";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "zsh" {
    package = field type.derivation { default = packages.zsh; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) program_directories;
      inherit (settings) package;
      program_path = concatStringsSep ":" program_directories;
      program_directory_line = optionalString (
        program_directories != [ ]
      ) "    export PATH=\"${program_path}:$PATH\"";
      environment_file = template ./foreign_code/zshenv {
        "@zsh@" = "${package}";
        "@program_directories@" = program_directory_line;
      };
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [
            package
            nix-zsh-completions
          ];
          configuration_files = [
            {
              path = "/etc/zshenv";
              source = "${environment_file}";
            }
            {
              path = "/etc/zprofile";
              source = "${./foreign_code/zprofile}";
            }
            {
              path = "/etc/zshrc";
              source = "${run_commands}";
            }
            {
              path = "/etc/zinputrc";
              source = "${./foreign_code/zinputrc}";
            }
          ];
        })
      ];
    };
}
