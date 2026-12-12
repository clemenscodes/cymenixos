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
  inherit (ports) preferences;
  inherit (ports.flavors.applications.games) launchers;
  command = "EpicGamesLauncher";
in
adapter {
  port = launchers;
  name = "epic_games_launcher";
  receivers = [ preferences ];
  settings = structure "epic_games_launcher" {
    package = structure.field (type.option type.derivation) { default = null; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (dependencies) keyboard;
      keyboard_registry =
        if keyboard == null then null else keyboard.registry.directory;
      package =
        if settings.package == null then
          packages.callPackage ./package { inherit keyboard_registry; }
        else
          settings.package;
    in
    {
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
