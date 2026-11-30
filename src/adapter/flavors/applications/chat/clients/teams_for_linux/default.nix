{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) teams-for-linux;
  inherit (core.module_system) adapter contribution;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.chat) clients;
in
adapter {
  port = clients;
  name = "teams_for_linux";
  receivers = [ preferences ];
  implementation = _: {
    interface = {
      command = "teams-for-linux";
      desktop_entry = "teams-for-linux.desktop";
      media_types = [ "x-scheme-handler/msteams" ];
    };
    contributions = [
      (contribution preferences {
        programs = [ teams-for-linux ];
        persistence.directories = [ ".config/teams-for-linux" ];
      })
    ];
  };
}
