{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.process.structures) duration;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  difference_states = type.enumeration [
    "display"
    "concealment"
  ];
  warning = structure "direnv warning" {
    timeout = field (type.option duration) { default = null; };
  };
  library_template = readFile ./foreign_code/nix-direnv.sh;
  initialization_template = readFile ./foreign_code/initialization.zsh;
  configuration_template = readFile ./foreign_code/direnv.toml;
  configuration_text =
    settings:
    let
      inherit (settings.warning) timeout;
      concealment_lines = optional (
        settings.environment_difference == "concealment"
      ) "hide_env_diff = true";
      timeout_lines = optional (
        timeout != null
      ) "warn_timeout = \"${toString timeout.milliseconds}ms\"";
      lines = concealment_lines ++ timeout_lines;
    in
    replaceStrings [ "@global_settings@" ] [ (concatStringsSep "\n" lines) ]
      configuration_template;
  library_file =
    extension:
    let
      library_text =
        replaceStrings [ "@nix_direnv@" ] [ "${extension}" ]
          library_template;
    in
    {
      path = ".config/direnv/lib/nix-direnv.sh";
      source = "${writeText "nix-direnv.sh" library_text}";
    };
in
adapter {
  port = shell.project_variables;
  name = "direnv";
  receivers = [
    shell
    preferences
  ];
  settings = structure "direnv" {
    package = field type.derivation { default = packages.direnv; };
    environment_difference = field difference_states { default = "display"; };
    warning = field warning { default = { }; };
    nix_extension = field (type.option type.derivation) { default = null; };
  };
  implementation =
    { settings, ... }:
    let
      direnv = settings.package;
      extension = settings.nix_extension;
      extensions = optional (extension != null) extension;
      initialization =
        replaceStrings [ "@direnv@" ] [ "${direnv}" ]
          initialization_template;
      configuration = writeText "direnv.toml" (configuration_text settings);
    in
    {
      contributions = [
        (contribution shell { initialization.body.zsh = initialization; })
        (contribution preferences {
          programs = [ direnv ] ++ extensions;
          persistence.directories = [ ".local/share/direnv" ];
          files = [
            {
              path = ".config/direnv/direnv.toml";
              source = "${configuration}";
            }
          ]
          ++ map library_file extensions;
        })
      ];
    };
}
