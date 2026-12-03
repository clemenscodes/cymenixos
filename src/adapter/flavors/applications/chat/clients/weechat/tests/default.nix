{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling packages;
  inherit (builtins)
    filter
    head
    isString
    length
    match
    split
    toString
    ;
  inherit (packages.weechatScripts) weechat-go;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names;
  client_node = cymenixos.tree.nodes."flavors/applications/chat/clients";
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
  program =
    settings:
    head (contribution.values [ "programs" ] (client settings).contributions);
  program_path = settings: toString (program settings);
  command_presence = command: isString command && command != "";
  script_commands =
    settings:
    let
      launcher = head (program settings).paths;
      run_command = head (match ".*--run-command '([^']*)'.*" launcher.text);
    in
    filter command_presence (split ";" run_command);
  script_file = command: head (match "/script load .*/share/(.*)" command);
  script_files = settings: map script_file (script_commands settings);
in
[
  {
    name = "a flavor with weechat assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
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
    name = "weechat loads every script of its settings at its start, in their order";
    outcome = script_files { };
    expectation = [
      "notify_send.py"
      "grep.py"
      "go.py"
      "autosort.py"
      "url_hint.py"
      "multiline.pl"
      "highmon.pl"
      "edit.py"
    ];
  }
  {
    name = "weechat loads a script from the package of that script";
    outcome = script_commands { scripts = [ weechat-go ]; };
    expectation = [ "/script load ${weechat-go}/share/go.py" ];
  }
  {
    name = "weechat without scripts loads none";
    outcome = script_commands { scripts = [ ]; };
    expectation = [ ];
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
    expectation.application = {
      command = "weechat";
      desktop_entry = "weechat.desktop";
      media_types = [
        "x-scheme-handler/irc"
        "x-scheme-handler/ircs"
      ];
    };
  }
]
