{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins) readFile replaceStrings;
  inherit (packages) lib writeText;
  inherit (lib) getExe optional optionals;
  inherit (structure) field;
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
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  kernel_interfaces = [ "linux" ];
  realizations = [
    "home"
    "shell"
  ];
  settings = structure "gh" {
    packages = field gh_packages { default = { }; };
    token = field (type.option cymenixos.secrets.structures.secret) {
      default = null;
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      token_presence = settings.token != null;
      token_secret = cymenixos.secrets.reading {
        publications = dependencies.secrets;
        path = [
          "adapters"
          "gh"
          "token"
        ];
        name = "gh/token";
        source = settings.token;
        owner = entries.user;
      };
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
      errors = theme_concern.errors ++ optionals token_presence token_secret.errors;
      interface.credentials = map credential credential_addresses;
      interface.realization = {
        home = [
          {
            programs = [
              command_line
              dashboard
            ];
            files = [ configuration_entry ] ++ dashboard_entries;
            links = [ extension_link ];
            secrets = optional token_presence token_secret.offer;
          }
        ];
        shell = optional token_presence {
          initialization.body.z_shell =
            replaceStrings [ "@token_file@" ] [ token_secret.path ]
              token_template;
        };
      };
    };
}
