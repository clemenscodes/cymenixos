{ cymenixos, platform }:
let
  inherit (cymenixos) contribution type;
  inherit (builtins) match readFile replaceStrings;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    file_source
    program_names
    ;
  client_node = cymenixos.tree.nodes."flavors/applications/chat/clients";
  adapter = client_node.adapters.irssi;
  client =
    nick:
    instance {
      applications.chat.clients.irc_client = {
        adapter = "irssi";
        adapters.irssi = { inherit nick; };
      };
      key = "chat.clients.irc_client";
    };
  default_assembly = client "alice";
  inherit (default_assembly) contributions interface;
  configuration_path = ".irssi/config";
  configuration_source =
    nick: file_source configuration_path (client nick).contributions;
  template = readFile ../foreign_code/config;
  configuration_text = nick: replaceStrings [ "@nick@" ] [ nick ] template;
  nick_line =
    nick: match ".*\n    nick = \"([^\"]*)\";\n.*" (configuration_text nick);
  nick_configuration = nick: {
    source = configuration_source nick;
    nick = nick_line nick;
  };
  expected_configuration = nick: {
    source = "${writeText "irssi-config" (configuration_text nick)}";
    nick = [ nick ];
  };
  nicks = [
    "alice"
    "bob"
  ];
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with irssi assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "irssi installs irssi for its user";
    outcome = program_names contributions;
    expectation = [ "irssi" ];
  }
  {
    name = "irssi places its configuration in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ configuration_path ];
  }
  {
    name = "the nick of irssi is the nick of its configuration";
    outcome = map nick_configuration nicks;
    expectation = map expected_configuration nicks;
  }
  {
    name = "irssi without its nick misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "irssi keeps no directory";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] contributions;
    expectation = [ ];
  }
  {
    name = "irssi names its command and no desktop entry";
    outcome = interface;
    expectation.application = {
      command = "irssi";
      desktop_entry = null;
      media_types = [ ];
    };
  }
]
