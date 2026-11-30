{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) bitwarden-cli bitwarden-desktop;
  inherit (core.module_system) adapter contribution type;
  inherit (ports) preferences;
  inherit (ports.flavors.session) desktop;
in
adapter {
  port = ports.flavors.applications.passwords;
  name = "bitwarden";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  implementation =
    { dependencies, ... }:
    let
      desktop_presence = dependencies.desktop != null;
      package = if desktop_presence then bitwarden-desktop else bitwarden-cli;
    in
    {
      contributions = [
        (contribution preferences {
          programs = [ package ];
          persistence.directories = [ ".config/Bitwarden" ];
        })
      ];
    };
}
