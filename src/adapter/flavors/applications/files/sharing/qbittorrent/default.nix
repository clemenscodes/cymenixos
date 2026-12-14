{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  command = "qbittorrent";
in
adapter {
  port = ports.flavors.applications.files.sharing;
  name = "qbittorrent";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  settings = structure "qbittorrent" {
    package = field type.derivation { default = packages.qbittorrent; };
  };
  implementation =
    { settings, ... }:
    {
      interface.application = {
        inherit command;
        media_types = [
          "application/x-bittorrent"
          "x-scheme-handler/magnet"
        ];
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "org.qbittorrent.qBittorrent.desktop";
        };
        home = [
          {
            programs = [ settings.package ];
            persistence.directories = [
              ".config/qBittorrent"
              ".local/share/qBittorrent"
            ];
          }
        ];
      };
    };
}
