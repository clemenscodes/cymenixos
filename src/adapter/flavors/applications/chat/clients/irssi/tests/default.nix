{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (cymenixos.packages) writeText;
  inherit (cymenixos.packages.lib) concatMapStrings;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    file_source
    implementation_values
    program_names
    ;
  client_node = cymenixos.tree.nodes."flavors/applications/chat/clients";
  adapter = client_node.adapters.irssi;
  client =
    settings:
    instance {
      applications.chat.clients = {
        adapter = [ "irssi" ];
        adapters.irssi = settings;
      };
      key = "chat.clients.adapters.irssi";
    };
  default_assembly = client { nick = "alice"; };
  inherit (default_assembly) contributions interface;
  configuration_path = ".irssi/config";
  file_text = _: text: text;
  text_cymenixos = cymenixos // {
    packages = cymenixos.packages // {
      writeText = file_text;
    };
  };
  text_irssi = import ../. { cymenixos = text_cymenixos; };
  concern_text =
    {
      value,
      theme ? null,
      region ? null,
      node ? { },
    }:
    file_source configuration_path (
      implementation_values (
        text_irssi.implementation {
          node = filling {
            type = cymenixos.tree.ports.flavors.applications.chat.clients.settings;
            value = node;
          };
          settings = filling {
            type = adapter.settings;
            inherit value;
          };
          dependencies = { inherit theme region; };
        }
      )
    );
  configuration_text = value: concern_text { inherit value; };
  setting_line = line: "    ${line}\n";
  interface_settings_text = lines: ''
    settings = {
      core = {
        settings_autosave = "no";
      };
      "fe-common/core" = {
    ${concatMapStrings setting_line lines}  };
    };

    aliases = {
    };

    chatnets = {
    };

    servers = (
    );

    channels = (
    );
  '';
  clock = hour_cycle: {
    clock = {
      inherit hour_cycle;
      patterns.time = null;
    };
  };
  themed_client =
    node:
    instance {
      applications.chat.clients = {
        adapter = [ "irssi" ];
        adapters.irssi.nick = "alice";
      }
      // node;
      flavor.appearance.theme.adapter = "catppuccin";
      key = "chat.clients.adapters.irssi";
    };
  theme_path = ".irssi/cymenixos.theme";
  theme_source = assembly: file_source theme_path assembly.contributions;
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  network_free_text = ''
    settings = {
      core = {
        settings_autosave = "no";
      };
    };

    aliases = {
    };

    chatnets = {
    };

    servers = (
    );

    channels = (
    );
  '';
  libera_text = ''
    settings = {
      core = {
        settings_autosave = "no";
      };
    };

    aliases = {
    };

    chatnets = {
      liberachat = {
        type = "IRC";
        nick = "al\"ice";
        autosendcmd = "";
      };
    };

    servers = (
      {
        chatnet = "liberachat";
        address = "irc.libera.chat";
        port = "6697";
        use_tls = "yes";
        tls_verify = "yes";
        autoconnect = "yes";
      },
      {
        chatnet = "liberachat";
        address = "irc.eu.libera.chat";
        port = "7000";
        use_tls = "yes";
        tls_verify = "yes";
        autoconnect = "no";
      }
    );

    channels = (
      {
        name = "#nixos";
        chatnet = "liberachat";
        autojoin = "yes";
      }
    );
  '';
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
    name = "irssi installs the package of its settings";
    outcome =
      program_names
        (client {
          nick = "alice";
          package = cymenixos.packages.weechat;
        }).contributions;
    expectation = [ "weechat-bin-env" ];
  }
  {
    name = "irssi places its configuration in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ configuration_path ];
  }
  {
    name = "the configuration of irssi in the machine is the text of its implementation";
    outcome = file_source configuration_path contributions;
    expectation = "${writeText "irssi-config" (configuration_text {
      nick = "alice";
    })}";
  }
  {
    name = "irssi connects to no network by default";
    outcome = configuration_text { nick = "alice"; };
    expectation = network_free_text;
  }
  {
    name = "every network of irssi names its servers over verified TLS and its channels";
    outcome = configuration_text {
      nick = "al\"ice";
      networks.liberachat = {
        servers = [
          {
            address = "irc.libera.chat";
            autoconnection = true;
          }
          {
            address = "irc.eu.libera.chat";
            port = 7000;
          }
        ];
        channels = [ "#nixos" ];
      };
    };
    expectation = libera_text;
  }
  {
    name = "irssi without its nick misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a server of irssi without its address misses a field";
    outcome = settings_errors {
      nick = "alice";
      networks.liberachat.servers = [ { port = 6697; } ];
    };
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
      window_class = null;
    };
  }
  {
    name = "a theme of its user gives irssi a theme of its palette";
    outcome = entry_paths "files" (themed_client { }).contributions;
    expectation = [
      configuration_path
      theme_path
    ];
  }
  {
    name = "irssi turns on the theme of the palette and colors of 24 bits";
    outcome = concern_text {
      value.nick = "alice";
      theme = { };
    };
    expectation = interface_settings_text [
      "theme = \"cymenixos\";"
      "colors_ansi_24bit = \"yes\";"
    ];
  }
  {
    name = "an exception of the accent changes the theme of irssi";
    outcome =
      theme_source (themed_client { }) == theme_source (themed_client {
        appearance.theme.palette.accent = "#ed8796";
      });
    expectation = false;
  }
  {
    name = "an absence of the theme in its exception keeps the colors of irssi";
    outcome =
      entry_paths "files"
        (themed_client { appearance.theme.presence = "absence"; }).contributions;
    expectation = [ configuration_path ];
  }
  {
    name = "the clock of the region decides the timestamps of irssi";
    outcome = {
      twelve = concern_text {
        value.nick = "alice";
        region = clock "twelve_hour_cycle";
      };
      locale = concern_text {
        value.nick = "alice";
        region = clock null;
      };
    };
    expectation = {
      twelve = interface_settings_text [ "timestamp_format = \"%I:%M %p\";" ];
      locale = network_free_text;
    };
  }
  {
    name = "an absence of the region in its exception keeps the timestamps of irssi";
    outcome = concern_text {
      value.nick = "alice";
      region = clock "twelve_hour_cycle";
      node.region.presence = "absence";
    };
    expectation = network_free_text;
  }
]
