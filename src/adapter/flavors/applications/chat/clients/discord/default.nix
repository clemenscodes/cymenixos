{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins) concatStringsSep;
  inherit (packages) discord lib;
  inherit (lib) optional;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  inherit (clients.structures) command_line;
  inherit (ports.flavors.session) desktop;
  chromium_arguments = cymenixos.linux.applications.chromium_arguments {
    inherit packages;
  };
in
adapter {
  port = clients;
  name = "discord";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  settings = structure "discord" {
    package = field type.derivation { default = discord; };
    command_line = field command_line { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings.command_line) features;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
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
        command = "discord";
        desktop_entry = "discord.desktop";
        media_types = [ "x-scheme-handler/discord" ];
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          persistence.directories = [ ".config/discord" ];
        })
      ];
    };
}
