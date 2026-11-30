{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep readFile replaceStrings;
  inherit (packages)
    coreutils
    gnugrep
    jq
    lib
    writeShellApplication
    ;
  inherit (lib) getExe optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (core) process;
  inherit (ports.flavors.session) shell;
  inherit (ports) preferences;
  herdr_package = packages.herdr.overrideAttrs (herdr_attributes: {
    patches = (herdr_attributes.patches or [ ]) ++ [
      ./foreign_code/attach_tab.patch
    ];
  });
  conclusion_template = readFile ./foreign_code/closing_initialization.zsh;
  conclusion = replaceStrings [ "@jq@" ] [ (getExe jq) ] conclusion_template;
  registration_template = readFile ./foreign_code/machine_registration.sh;
  registration_placeholders = [
    "@herdr@"
    "@machines@"
  ];
in
adapter {
  port = shell.multiplexer;
  name = "herdr";
  receivers = [
    shell
    preferences
  ];
  settings = structure "herdr" {
    package = field type.derivation { default = herdr_package; };
    machines = list_field type.text;
  };
  implementation =
    { settings, contributions, ... }:
    let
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
        (getExe package)
        (concatStringsSep " " machines)
      ];
      registration_text =
        replaceStrings registration_placeholders registration_values
          registration_template;
      machine_registration = writeShellApplication {
        name = "herdr-machines";
        runtimeInputs = [
          coreutils
          gnugrep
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
              source = "${./foreign_code/config.toml}";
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
