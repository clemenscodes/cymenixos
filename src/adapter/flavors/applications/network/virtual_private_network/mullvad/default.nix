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
  inherit (builtins)
    any
    attrValues
    concatStringsSep
    filter
    toJSON
    ;
  inherit (packages) coreutils jq writeShellApplication;
  inherit (structure) option_field;
  inherit (packages.lib) optional;
  palettes = type.enumeration [
    "single_color"
    "multiple_colors"
  ];
  icon = structure "mullvad icon" {
    palette = option_field palettes;
  };
  switch_values = {
    presence = "true";
    absence = "false";
  };
  palette_values = {
    single_color = "true";
    multiple_colors = "false";
  };
  assignment =
    key: value_table: value:
    if value == null then null else ".${key} = ${value_table.${value}}";
  assignment_presence = stated_assignment: stated_assignment != null;
  panel_service_presence = panel: panel.notifications != null;
  service_presence =
    { notifications, panels }:
    notifications != null || any panel_service_presence (attrValues panels);
  notification_presence =
    stated_presence: dependencies:
    if stated_presence != null then
      stated_presence
    else if service_presence dependencies then
      null
    else
      "absence";
  locale_assignment =
    region:
    if region == null then
      null
    else
      ".preferredLocale = ${toJSON region.language.code}";
  application =
    package:
    writeShellApplication {
      name = "mullvad-gui";
      runtimeInputs = [
        coreutils
        jq
      ];
      text = ''
        settings_directory="''${XDG_CONFIG_HOME:-$HOME/.config}/Mullvad VPN"
        settings_file="$settings_directory/gui_settings.json"
        mkdir --parents "$settings_directory"
        if [ ! -s "$settings_file" ]; then
          printf '{}' > "$settings_file"
        fi
        if [ "$#" -gt 0 ]; then
          jq --compact-output "$1" "$settings_file" > "$settings_file.new"
          mv "$settings_file.new" "$settings_file"
        fi
        exec ${package}/bin/mullvad-vpn
      '';
    };
in
adapter {
  port = ports.flavors.applications.network.virtual_private_network;
  name = "mullvad";
  receivers = [ ports.preferences ];
  settings = structure "mullvad" {
    package = structure.field type.derivation {
      default = packages.mullvad-vpn;
    };
    icon = structure.field icon { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      notifications = notification_presence node.notifications {
        inherit (dependencies) notifications panels;
      };
      stated_assignments = [
        (assignment "startMinimized" switch_values node.startup.minimization)
        (assignment "monochromaticIcon" palette_values settings.icon.palette)
        (assignment "enableSystemNotifications" switch_values notifications)
        (locale_assignment region_concern.value)
      ];
      assignments = filter assignment_presence stated_assignments;
      settings_filter = concatStringsSep " | " assignments;
      application_program = "${application package}/bin/mullvad-gui";
      application_service = {
        name = "mullvad_gui";
        invocation = process.invocation application_program (
          optional (assignments != [ ]) settings_filter
        );
      };
    in
    {
      inherit (region_concern) errors;
      contributions = [
        (contribution ports.preferences {
          programs = [ package ];
          session.services.graphical_session = [ application_service ];
          persistence.directories = [ ".config/Mullvad VPN" ];
        })
      ];
    };
}
