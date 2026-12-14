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
  inherit (builtins)
    any
    attrValues
    concatStringsSep
    filter
    toJSON
    ;
  inherit (packages) coreutils jq writeShellApplication;
  inherit (structure) option_field;
  inherit (packages.lib) boolToString optional;
  icon = structure "mullvad icon" {
    single_color = option_field type.boolean;
  };
  switch_assignment =
    key: activation:
    if activation == null then null else ".${key} = ${boolToString activation}";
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
      false;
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
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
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
        (switch_assignment "startMinimized" node.startup.minimization)
        (switch_assignment "monochromaticIcon" settings.icon.single_color)
        (switch_assignment "enableSystemNotifications" notifications)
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
      interface.realization = {
        home = [
          {
            programs = [ package ];
            session.services.graphical_session = [ application_service ];
            persistence.directories = [ ".config/Mullvad VPN" ];
          }
        ];
      };
    };
}
