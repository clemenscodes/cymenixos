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
  inherit (builtins) any attrValues toJSON;
  inherit (packages) lib teams-for-linux writeText;
  inherit (lib) optional optionalAttrs;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  inherit (clients.structures) command_line;
  inherit (ports.flavors.session) desktop;
  inherit (cymenixos.linux) applications;
  chromium_arguments = applications.chromium_arguments { inherit packages; };
  argument_package = applications.argument_package { inherit packages; };
  command = "teams-for-linux";
  configuration_entry = configuration: {
    path = ".config/teams-for-linux/config.json";
    source = "${writeText "teams-for-linux-config.json" (toJSON configuration)}";
  };
  panel_service_presence = panel: panel.notifications != null;
  service_presence =
    { notifications, panels }:
    notifications != null || any panel_service_presence (attrValues panels);
  notification_configuration =
    notifications: service:
    if notifications == "absence" then
      { disableNotifications = true; }
    else if notifications == "presence" && service then
      { notificationMethod = "electron"; }
    else
      { };
in
adapter {
  port = clients;
  name = "teams_for_linux";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  settings = structure "teams_for_linux" {
    package = field type.derivation { default = teams-for-linux; };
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
      arguments = chromium_arguments {
        inherit (dependencies) desktop;
        inherit (features) activations deactivations;
        arguments = settings.command_line.arguments ++ theme_arguments;
      };
      theme_set = optionalAttrs (theme != null) { followSystemTheme = true; };
      region_set = optionalAttrs (region != null) {
        spellCheckerLanguages = [ region.language.tag ];
      };
      notification_set =
        notification_configuration node.notifications
          (service_presence {
            inherit (dependencies) notifications panels;
          });
      configuration = theme_set // region_set // notification_set;
      configuration_entries = optional (configuration != { }) (
        configuration_entry configuration
      );
      package = argument_package {
        inherit (settings) package;
        inherit command arguments;
      };
    in
    {
      errors = theme_concern.errors ++ region_concern.errors;
      interface.application = {
        inherit command;
        desktop_entry = "teams-for-linux.desktop";
        media_types = [ "x-scheme-handler/msteams" ];
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          files = configuration_entries;
          persistence.directories = [ ".config/teams-for-linux" ];
        })
      ];
    };
}
