{
  cymenixos,
  fixture,
}:
let
  inherit (fixture) instance program_names;
  key = "files.sharing.adapters.qbittorrent";
  default_assembly = instance {
    applications.files.sharing.adapter = [ "qbittorrent" ];
    inherit key;
  };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  persistent_paths = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] homes;
in
[
  {
    name = "a flavor with qbittorrent assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "qbittorrent installs qbittorrent for its user";
    outcome = program_names homes;
    expectation = [ "qbittorrent" ];
  }
  {
    name = "qbittorrent retains its settings and the state of its torrents";
    outcome = persistent_paths;
    expectation = [
      ".config/qBittorrent"
      ".local/share/qBittorrent"
    ];
  }
  {
    name = "qbittorrent names its command and opens files of torrents and magnet links";
    outcome = interface;
    expectation = {
      aliases = { };
      application = {
        command = "qbittorrent";
        media_types = [
          "application/x-bittorrent"
          "x-scheme-handler/magnet"
        ];
      };
    };
  }
  {
    name = "qbittorrent offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "qbittorrent";
        desktop_entry = "org.qbittorrent.qBittorrent.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "the package of qbittorrent is the program of its user";
    outcome =
      program_names
        (instance {
          applications.files.sharing = {
            adapter = [ "qbittorrent" ];
            adapters.qbittorrent.package = cymenixos.packages.transmission_4-qt;
          };
          inherit key;
        }).realization.home;
    expectation = [ "transmission" ];
  }
]
