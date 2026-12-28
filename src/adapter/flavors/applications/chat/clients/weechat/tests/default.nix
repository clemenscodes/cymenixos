{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling packages;
  inherit (builtins)
    filter
    head
    isString
    match
    split
    toString
    ;
  inherit (packages.weechatScripts)
    weechat-notify-send
    weechat-go
    multiline
    ;
  inherit (fixture) instance program_names;
  client_node = cymenixos.tree.nodes."flavors/applications/chat/clients";
  adapter = client_node.adapters.weechat;
  client =
    settings:
    instance {
      applications.chat.clients = {
        adapter = [ "weechat" ];
        adapters.weechat = settings;
      };
      key = "chat.clients.adapters.weechat";
    };
  default_assembly = client { };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  session_settings.session.name = "weechat-screen";
  session_homes = (client session_settings).realization.home;
  login_services = cymenixos.linux.field_values [
    "session"
    "services"
    "login"
  ];
  service = head (login_services session_homes);
  argument_text = argument: argument.text;
  program =
    settings:
    head (
      cymenixos.linux.field_values [ "programs" ] (client settings).realization.home
    );
  program_path = settings: toString (program settings);
  command_presence = command: isString command && command != "";
  regional_client =
    settings:
    instance {
      applications.chat.clients = {
        adapter = [ "weechat" ];
        adapters.weechat = settings;
      };
      flavor.region = {
        adapter = "glibc";
        language = "de_DE.UTF-8";
        clock.hour_cycle = "twelve_hour_cycle";
      };
      key = "chat.clients.adapters.weechat";
    };
  launcher_commands =
    assembly:
    let
      launcher =
        head
          (head (cymenixos.linux.field_values [ "programs" ] assembly.realization.home))
          .paths;
      run_command = head (match ".*--run-command '([^']*)'.*" launcher.text);
    in
    filter command_presence (split ";" run_command);
  script_commands = settings: launcher_commands (client settings);
  script_file = command: head (match "/script load .*/share/(.*)" command);
  script_files = settings: map script_file (script_commands settings);
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
in
[
  {
    name = "a flavor with weechat assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "weechat installs weechat alone for its user by default";
    outcome = program_names homes;
    expectation = [ "weechat-bin-env" ];
  }
  {
    name = "weechat loads no script by default";
    outcome = filled_settings.scripts;
    expectation = [ ];
  }
  {
    name = "weechat without scripts loads none";
    outcome = script_commands { };
    expectation = [ ];
  }
  {
    name = "weechat loads every script of its settings at its start, in their order";
    outcome = script_files {
      scripts = [
        weechat-notify-send
        weechat-go
        multiline
      ];
    };
    expectation = [
      "notify_send.py"
      "go.py"
      "multiline.pl"
    ];
  }
  {
    name = "weechat loads a script from the package of that script";
    outcome = script_commands { scripts = [ weechat-go ]; };
    expectation = [ "/script load ${weechat-go}/share/go.py" ];
  }
  {
    name = "the clock of the region decides the time of the buffers of weechat";
    outcome = launcher_commands (regional_client { });
    expectation = [ "/set weechat.look.buffer_time_format %I:%M %p" ];
  }
  {
    name = "an absence of the region in its exception retains the time of weechat";
    outcome = launcher_commands (regional_client {
      region = null;
    });
    expectation = [ ];
  }
  {
    name = "weechat starts no session by default";
    outcome = {
      name = filled_settings.session.name;
      services = login_services homes;
    };
    expectation = {
      name = null;
      services = [ ];
    };
  }
  {
    name = "weechat runs in the screen session of its settings from the login";
    outcome = {
      inherit (service) name;
      arguments = map argument_text service.invocation.arguments;
      programs = program_names session_homes;
    };
    expectation = {
      name = "weechat";
      arguments = [
        "-D"
        "-m"
        "-S"
        "weechat-screen"
        "${program_path session_settings}/bin/weechat"
      ];
      programs = [
        "weechat-bin-env"
        "screen"
      ];
    };
  }
  {
    name = "weechat retains its configuration and its data";
    outcome = cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] homes;
    expectation = [
      ".config/weechat"
      ".local/share/weechat"
    ];
  }
  {
    name = "weechat names its command, its desktop entry and the links of IRC";
    outcome = interface;
    expectation = {
      aliases = { };
      application = {
        command = "weechat";
        media_types = [
          "x-scheme-handler/irc"
          "x-scheme-handler/ircs"
        ];
      };
    };
  }
  {
    name = "weechat offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "weechat";
        desktop_entry = "weechat.desktop";
        window_class = null;
      }
    ];
  }
]
