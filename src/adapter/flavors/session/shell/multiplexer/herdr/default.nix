{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    readFile
    replaceStrings
    ;
  inherit (packages)
    coreutils
    jq
    lib
    writeShellApplication
    writeText
    ;
  inherit (lib) getExe optional;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.appearance) theme;
  inherit (ports) preferences;
  foreign_configuration = readFile ./foreign_code/config.toml;
  theme_names = {
    dark_mode = "catppuccin";
    light_mode = "catppuccin-latte";
  };
  theme_template = readFile ./foreign_code/theme.toml;
  theme_text =
    stated_theme:
    let
      name = theme_names.${stated_theme.mode};
      palette_template = replaceStrings [ "@theme_name@" ] [ name ] theme_template;
    in
    cymenixos.appearance.palette_text stated_theme.palette palette_template;
  herdr_package = packages.herdr.overrideAttrs (herdr_attributes: {
    patches = (herdr_attributes.patches or [ ]) ++ [
      ./foreign_code/attach_tab.patch
    ];
  });
  conclusion_template = readFile ./foreign_code/closing_initialization.zsh;
  conclusion = replaceStrings [ "@jq@" ] [ (getExe jq) ] conclusion_template;
  registration_template = readFile ./foreign_code/machine_registration.sh;
  registration_placeholders = [ "@machines@" ];
in
adapter {
  port = shell.multiplexer;
  name = "herdr";
  receivers = [
    shell
    preferences
  ];
  dependencies.theme = type.option (type.adapter theme);
  settings = structure "herdr" {
    package = field type.derivation { default = herdr_package; };
    machines = list_field type.text;
  };
  implementation =
    {
      settings,
      dependencies,
      contributions,
      ...
    }:
    let
      configuration_text =
        if dependencies.theme == null then
          foreign_configuration
        else
          foreign_configuration + theme_text dependencies.theme;
      configuration = writeText "config.toml" configuration_text;
      inherit (settings) package machines;
      labels = contribution.values [ "labels" ] contributions;
      label_command =
        label:
        writeShellApplication {
          inherit (label) name;
          runtimeInputs = [
            package
            jq
          ];
          runtimeEnv = {
            LABEL_PROGRAM = label.program;
            LABEL_AGENT = label.agent;
          };
          text = readFile ./label_report.sh;
        };
      label_commands = map label_command labels;
      session_list = writeShellApplication {
        name = "herdr-ls";
        runtimeInputs = [
          package
          jq
        ];
        text = readFile ./foreign_code/session_list.sh;
      };
      registration_values = [
        (concatStringsSep " " machines)
      ];
      registration_text =
        replaceStrings registration_placeholders registration_values
          registration_template;
      machine_registration = writeShellApplication {
        name = "herdr-machines";
        runtimeInputs = [
          coreutils
          jq
        ];
        text = registration_text;
      };
      registration_program = "${machine_registration}/bin/herdr-machines";
      registration = process.invocation registration_program [ ];
      registration_step = process.step "herdr_machines" registration { };
      machine_steps = optional (machines != [ ]) registration_step;
    in
    {
      contributions = [
        (contribution shell {
          aliases.tls = "herdr-ls";
          initialization.conclusion.zsh = conclusion;
        })
        (contribution preferences {
          programs = [
            package
            session_list
          ]
          ++ label_commands;
          files = [
            {
              path = ".config/herdr/config.toml";
              source = "${configuration}";
            }
          ];
          persistence.directories = [
            ".config/herdr"
            ".local/state/herdr"
          ];
          activation.steps = machine_steps;
        })
      ];
    };
}
