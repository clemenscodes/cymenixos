{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) element-desktop;
  inherit (core.module_system) adapter contribution;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
in
adapter {
  port = clients;
  name = "element";
  receivers = [ preferences ];
  implementation = _: {
    interface = {
      command = "element-desktop";
      desktop_entry = "element-desktop.desktop";
      media_types = [
        "x-scheme-handler/element"
        "x-scheme-handler/io.element.desktop"
      ];
    };
    contributions = [
      (contribution preferences {
        programs = [ element-desktop ];
        persistence.directories = [ ".config/Element" ];
      })
    ];
  };
}
