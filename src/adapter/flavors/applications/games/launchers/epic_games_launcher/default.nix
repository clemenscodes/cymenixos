{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (ports.flavors.applications.games) launchers;
  command = "EpicGamesLauncher";
in
adapter {
  port = launchers;
  name = "epic_games_launcher";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies.keyboard = type.option (type.adapter ports.flavors.input.keyboard);
  settings = structure "epic_games_launcher" {
    package = structure.field (type.option type.derivation) { default = null; };
  };
  implementation =
    { settings, dependencies, ... }:
    let
      inherit (dependencies) keyboard;
      keyboard_variables =
        if keyboard == null then [ ] else keyboard.session_variables;
      package =
        if settings.package == null then
          packages.callPackage ./package { inherit keyboard_variables; }
        else
          settings.package;
    in
    {
      interface.application = {
        inherit command;
        media_types = [ "x-scheme-handler/com.epicgames.launcher" ];
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "epic-games-launcher.desktop";
        };
        home = [
          {
            programs = [ package ];
            persistence.directories = [ ".local/share/com.epicgames.eglv2" ];
          }
        ];
      };
    };
}
