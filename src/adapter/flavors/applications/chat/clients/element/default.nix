{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    type
    ;
  inherit (builtins) concatStringsSep;
  inherit (packages) element-desktop;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
  inherit (ports.flavors.session) desktop;
  chromium_arguments = cymenixos.linux.applications.chromium_arguments {
    inherit packages;
  };
in
adapter {
  port = clients;
  name = "element";
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  implementation =
    { dependencies, ... }:
    let
      client_arguments = chromium_arguments { inherit (dependencies) desktop; };
      command_line = concatStringsSep " " client_arguments;
      package = element-desktop.override { commandLineArgs = command_line; };
    in
    {
      interface.application = {
        command = "element-desktop";
        desktop_entry = "element-desktop.desktop";
        media_types = [
          "x-scheme-handler/element"
          "x-scheme-handler/io.element.desktop"
        ];
      };
      contributions = [
        (contribution preferences {
          programs = [ package ];
          persistence.directories = [ ".config/Element" ];
        })
      ];
    };
}
