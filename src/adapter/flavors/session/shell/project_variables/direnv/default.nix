{ cymenixos, ... }:
let
  inherit (builtins) readFile replaceStrings;
  inherit (packages) direnv nix-direnv writeText;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  library_template = readFile ./foreign_code/nix-direnv.sh;
  library_text =
    replaceStrings [ "@nix_direnv@" ] [ "${nix-direnv}" ]
      library_template;
  library = writeText "nix-direnv.sh" library_text;
  initialization_template = readFile ./foreign_code/initialization.zsh;
  initialization =
    replaceStrings [ "@direnv@" ] [ "${direnv}" ]
      initialization_template;
in
adapter {
  port = shell.project_variables;
  name = "direnv";
  receivers = [
    shell
    preferences
  ];
  implementation = _: {
    contributions = [
      (contribution shell { initialization.body.zsh = initialization; })
      (contribution preferences {
        programs = [
          direnv
          nix-direnv
        ];
        persistence.directories = [ ".local/share/direnv" ];
        files = [
          {
            path = ".config/direnv/direnv.toml";
            source = "${./foreign_code/direnv.toml}";
          }
          {
            path = ".config/direnv/lib/nix-direnv.sh";
            source = "${library}";
          }
        ];
      })
    ];
  };
}
