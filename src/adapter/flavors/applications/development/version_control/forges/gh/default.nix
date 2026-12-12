{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) getExe;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  token_template = readFile ./foreign_code/token.zsh;
  configuration_template = readFile ./foreign_code/config.yml;
  credential_addresses = [
    "https://github.com"
    "https://gist.github.com"
  ];
  dashboard_template = readFile ./foreign_code/gh-dash.yml;
  gh_packages = structure "gh packages" {
    command_line = field type.derivation { default = packages.gh; };
    dashboard = field type.derivation { default = packages.gh-dash; };
  };
in
adapter {
  port = ports.flavors.applications.development.version_control.forges;
  name = "gh";
  receivers = [
    preferences
    shell
  ];
  settings = structure "gh" {
    packages = field gh_packages { default = { }; };
    token_file = field (type.option type.text) { default = null; };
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
      inherit (settings.packages) command_line dashboard;
      theme_presence = theme != null;
      credential_invocation = process.invocation (getExe command_line) [
        "auth"
        "git-credential"
      ];
      credential = address: {
        inherit address;
        invocation = credential_invocation;
      };
      protocol_text =
        if node.protocol == null then "" else "git_protocol: ${node.protocol}\n";
      configuration = writeText "config.yml" (
        replaceStrings [ "@protocol@" ] [ protocol_text ] configuration_template
      );
      configuration_entry = {
        path = ".config/gh/config.yml";
        source = "${configuration}";
      };
      dashboard_configuration = writeText "config.yml" (
        cymenixos.appearance.palette_text theme.palette dashboard_template
      );
      dashboard_entries = lib.optional theme_presence {
        path = ".config/gh-dash/config.yml";
        source = "${dashboard_configuration}";
      };
      extension_link = {
        path = ".local/share/gh/extensions/${dashboard.pname}";
        target = "${dashboard}/bin";
      };
    in
    {
      inherit (theme_concern) errors;
      interface.credentials = map credential credential_addresses;
      contributions = [
        (contribution preferences {
          programs = [
            command_line
            dashboard
          ];
          files = [ configuration_entry ] ++ dashboard_entries;
          links = [ extension_link ];
        })
      ]
      ++ lib.optional (settings.token_file != null) (
        contribution shell {
          initialization.body.zsh =
            replaceStrings
              [ "@token_file@" ]
              [
                settings.token_file
              ]
              token_template;
        }
      );
    };
}
