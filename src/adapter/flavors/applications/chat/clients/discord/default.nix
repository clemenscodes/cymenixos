{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins) concatStringsSep;
  inherit (packages) discord lib;
  inherit (lib) optional;
  inherit (structure) field;
  inherit (ports.flavors.applications.chat) clients;
  chromium_command_line =
    cymenixos.tree.families."flavors/applications/chromium_runtime".command_line;
  inherit (ports.flavors.session) desktop;
  chromium_arguments =
    cymenixos.tree.families."flavors/applications/chromium_runtime".arguments;
  command = "discord";
in
adapter {
  port = clients;
  name = "discord";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    desktop = type.option (type.adapter desktop);
    theme = type.option (type.adapter ports.flavors.appearance.theme);
    region = type.option (type.adapter ports.flavors.region);
  };
  settings = structure "discord" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    region = field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
    package = field type.derivation { default = discord; };
    command_line = field chromium_command_line { default = { }; };
  };
  implementation =
    {
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings.command_line) features;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = settings.region;
        path = [ "region" ];
      };
      theme = theme_concern.value;
      region = region_concern.value;
      dark_presence = theme != null && theme.mode == "dark_mode";
      theme_arguments = optional dark_presence "--force-dark-mode";
      region_arguments = optional (region != null) "--lang=${region.language.tag}";
      arguments =
        settings.command_line.arguments ++ theme_arguments ++ region_arguments;
      client_arguments = chromium_arguments {
        inherit (dependencies) desktop;
        inherit (features) activations deactivations;
        inherit arguments;
      };
      command_line_text = concatStringsSep " " client_arguments;
      package = settings.package.override { commandLineArgs = command_line_text; };
    in
    {
      errors = theme_concern.errors ++ region_concern.errors;
      interface.application = {
        inherit command;
        media_types = [ "x-scheme-handler/discord" ];
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "discord.desktop";
        };
        home = [
          {
            programs = [ package ];
            persistence.directories = [ ".config/discord" ];
          }
        ];
      };
    };
}
