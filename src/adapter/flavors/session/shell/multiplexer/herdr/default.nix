{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatMap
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
  inherit (lib) optional optionalString;
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (ports.flavors.session) shell;
  theme_template = readFile ./foreign_code/theme.toml;
  theme_text =
    stated_theme:
    cymenixos.appearance.palette_text stated_theme.palette theme_template;
  closing_initialization = readFile ./foreign_code/closing_initialization.zsh;
  attachment = readFile ./foreign_code/attachment.zsh;
  conclusion =
    stated_attachment:
    closing_initialization + optionalString stated_attachment attachment;
  registration_template = readFile ./foreign_code/machine_registration.sh;
  registration_placeholders = [ "@machines@" ];
in
adapter {
  port = shell.multiplexer;
  name = "herdr";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "shell"
    "home"
  ];
  settings = structure "herdr" {
    package = field type.derivation { default = packages.herdr; };
    machines = list_field type.text;
    configuration = field type.text { default = ""; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      configuration_text =
        if theme == null then
          settings.configuration
        else
          settings.configuration + theme_text theme;
      configuration = writeText "config.toml" configuration_text;
      inherit (settings) package machines;
      assistant_labels = assistant: assistant.labels;
      labels = concatMap assistant_labels (attrValues dependencies.assistants);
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
      registration_invocations = optional (machines != [ ]) registration;
    in
    {
      inherit (theme_concern) errors;
      interface.aliases.tls = "herdr-ls";
      interface.realization = {
        shell = [
          { initialization.conclusion.z_shell = conclusion node.automatic_attachment; }
        ];
        home = [
          {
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
            activation = registration_invocations;
          }
        ];
      };
    };
}
