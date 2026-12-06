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
  inherit (builtins) concatStringsSep;
  inherit (packages) coreutils jq writeShellApplication;
  settings_assignments = [
    ".startMinimized = true"
    ".monochromaticIcon = true"
    ".enableSystemNotifications = false"
  ];
  settings_filter = concatStringsSep " | " settings_assignments;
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
        jq --compact-output '${settings_filter}' "$settings_file" > "$settings_file.new"
        mv "$settings_file.new" "$settings_file"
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
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package;
      application_program = "${application package}/bin/mullvad-gui";
      application_service = {
        name = "mullvad_gui";
        invocation = process.invocation application_program [ ];
      };
    in
    {
      contributions = [
        (contribution ports.preferences {
          programs = [ package ];
          session.services.graphical_session = [ application_service ];
          persistence.directories = [ ".config/Mullvad VPN" ];
        })
      ];
    };
}
