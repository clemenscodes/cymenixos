{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    ;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.games) launchers;
  package = packages.callPackage ./package { };
  command = "EpicGamesLauncher";
in
adapter {
  port = launchers;
  name = "epic_games_launcher";
  receivers = [ preferences ];
  implementation = _: {
    interface.application = {
      inherit command;
      desktop_entry = "epic-games-launcher.desktop";
      media_types = [ "x-scheme-handler/com.epicgames.launcher" ];
    };
    contributions = [
      (contribution preferences {
        programs = [ package ];
        persistence.directories = [ ".local/share/com.epicgames.eglv2" ];
      })
    ];
  };
}
