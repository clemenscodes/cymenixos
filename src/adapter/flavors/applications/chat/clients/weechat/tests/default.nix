{ core, platform }:
let
  inherit (builtins) head length toString;
  inherit (core.module_system) contribution filling;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names;
  client_node = platform.tree.nodes."flavors/applications/chat/clients";
  adapter = client_node.adapters.weechat;
  client =
    settings:
    instance {
      applications.chat.clients.irc_client = {
        adapter = "weechat";
        adapters.weechat = settings;
      };
      key = "chat.clients.irc_client";
    };
  default_assembly = client { };
  inherit (default_assembly) contributions interface;
  login_services = contribution.values [
    "session"
    "services"
    "login"
  ];
  service = head (login_services contributions);
  argument_text = argument: argument.text;
  program_path =
    settings:
    toString (
      head (contribution.values [ "programs" ] (client settings).contributions)
    );
in
[
  {
    name = "a flavor with weechat assembles without errors";
    outcome = map core.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "weechat installs weechat and screen for its user";
    outcome = program_names contributions;
    expectation = [
      "weechat-bin-env"
      "screen"
    ];
  }
  {
    name = "weechat loads eight scripts by default";
    outcome =
      length
        (filling {
          type = adapter.settings;
          value = { };
        }).scripts;
    expectation = 8;
  }
  {
    name = "the scripts of weechat change its program";
    outcome = program_path { } == program_path { scripts = [ ]; };
    expectation = false;
  }
  {
    name = "weechat runs in the screen session weechat-screen from the login";
    outcome = {
      inherit (service) name;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "weechat";
      arguments = [
        "-D"
        "-m"
        "-S"
        "weechat-screen"
        "${program_path { }}/bin/weechat"
      ];
    };
  }
  {
    name = "weechat keeps its configuration and its data";
    outcome = contribution.values [
      "persistence"
      "directories"
    ] contributions;
    expectation = [
      ".config/weechat"
      ".local/share/weechat"
    ];
  }
  {
    name = "weechat names its command, its desktop entry and the links of IRC";
    outcome = interface;
    expectation = {
      command = "weechat";
      desktop_entry = "weechat.desktop";
      media_types = [
        "x-scheme-handler/irc"
        "x-scheme-handler/ircs"
      ];
    };
  }
]
