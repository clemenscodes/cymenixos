{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile;
  inherit (packages) lib writeText;
  inherit (lib) getExe;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  inherit (ports) preferences;
  inherit (core.concern) binding;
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
  receivers = [ preferences ];
  settings = structure "gh" {
    packages = field gh_packages { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      theme = binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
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
      configuration_entry = {
        path = ".config/gh/config.yml";
        source = "${./foreign_code/config.yml}";
      };
      dashboard_configuration = writeText "config.yml" (
        core.appearance.palette_text theme.palette dashboard_template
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
      errors = theme_errors;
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
      ];
    };
}
