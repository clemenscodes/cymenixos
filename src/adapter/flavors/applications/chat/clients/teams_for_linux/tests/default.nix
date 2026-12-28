{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling;
  inherit (builtins) head match;
  inherit (fixture)
    entry_paths
    file_source
    instance
    program_names
    ;
  inherit (cymenixos.packages) writeText;
  inherit (builtins) toJSON;
  adapter =
    cymenixos.tree.nodes."flavors/applications/chat/clients".adapters.teams_for_linux;
  wayland_pattern =
    ".*--ozone-platform=wayland --enable-wayland-ime "
    + "--enable-features=WaylandWindowDecorations.*";
  wayland_presence =
    desktop:
    let
      outcome = adapter.implementation {
        settings = filling {
          type = adapter.settings;
          value = { };
        };
        dependencies = {
          inherit desktop;
          theme = null;
          region = null;
          notifications = null;
          panels = { };
        };
      };
      program = head (
        cymenixos.linux.field_values [ "programs" ] outcome.interface.realization.home
      );
    in
    match wayland_pattern (program.buildCommand or "") != null;
  client =
    {
      flavor ? { },
      node ? { },
    }:
    instance {
      applications.chat.clients = {
        adapter = [ "teams_for_linux" ];
      }
      // node;
      inherit flavor;
      key = "chat.clients.adapters.teams_for_linux";
    };
  default_assembly = client { };
  configuration_path = ".config/teams-for-linux/config.json";
  catppuccin.appearance.theme.adapter = "catppuccin";
  german.region = {
    adapter = "glibc";
    language = "de_DE.UTF-8";
  };
  configuration =
    assembly: file_source configuration_path assembly.realization.home;
  file_paths = assembly: entry_paths "files" assembly.realization.home;
  expected_configuration =
    value: "${writeText "teams-for-linux-config.json" (toJSON value)}";
  installation =
    assembly:
    (head (cymenixos.linux.field_values [ "programs" ] assembly.realization.home))
    .buildCommand or "";
  dark_presence =
    assembly: match ".*--force-dark-mode.*" (installation assembly) != null;
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  persistent_paths = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] homes;
in
[
  {
    name = "a flavor with teams_for_linux assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "teams_for_linux installs teams-for-linux for its user";
    outcome = program_names homes;
    expectation = [ "teams-for-linux" ];
  }
  {
    name = "teams_for_linux retains its configuration";
    outcome = persistent_paths;
    expectation = [ ".config/teams-for-linux" ];
  }
  {
    name = "teams_for_linux names its command, desktop entry and links";
    outcome = interface;
    expectation = {
      aliases = { };
      application = {
        command = "teams-for-linux";
        media_types = [ "x-scheme-handler/msteams" ];
      };
    };
  }
  {
    name = "teams_for_linux offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "teams-for-linux";
        desktop_entry = "teams-for-linux.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "teams_for_linux on a desktop of Wayland runs as a client of Wayland";
    outcome = {
      wayland = wayland_presence { display_protocol = "wayland"; };
      x11 = wayland_presence { display_protocol = "x11"; };
      desktop_absence = wayland_presence null;
    };
    expectation = {
      wayland = true;
      x11 = false;
      desktop_absence = false;
    };
  }
  {
    name = "the arguments and the features of teams_for_linux reach its command line";
    outcome =
      let
        outcome = adapter.implementation {
          settings = filling {
            type = adapter.settings;
            value.command_line = {
              arguments = [ "--hidden" ];
              features.activations = [ "WebRTCPipeWireCapturer" ];
            };
          };
          dependencies = {
            desktop = null;
            theme = null;
            region = null;
            notifications = null;
            panels = { };
          };
        };
        program = head (
          cymenixos.linux.field_values [ "programs" ] outcome.interface.realization.home
        );
      in
      match ".*--hidden --enable-features=WebRTCPipeWireCapturer.*" (
        program.buildCommand or ""
      ) != null;
    expectation = true;
  }
  {
    name = "teams_for_linux writes no configuration without a theme, a region and notifications";
    outcome = file_paths default_assembly;
    expectation = [ ];
  }
  {
    name = "a theme of its user makes teams_for_linux follow it and go dark in a dark mode";
    outcome = {
      configuration = configuration (client {
        flavor = catppuccin;
      });
      dark = dark_presence (client {
        flavor = catppuccin;
      });
      plain = dark_presence default_assembly;
    };
    expectation = {
      configuration = expected_configuration { followSystemTheme = true; };
      dark = true;
      plain = false;
    };
  }
  {
    name = "an absence of the theme in its exception retains the look of teams_for_linux";
    outcome = {
      files = file_paths (client {
        flavor = catppuccin;
        node.adapters.teams_for_linux.appearance.theme = null;
      });
      dark = dark_presence (client {
        flavor = catppuccin;
        node.adapters.teams_for_linux.appearance.theme = null;
      });
    };
    expectation = {
      files = [ ];
      dark = false;
    };
  }
  {
    name = "the region of its user decides the spelling of teams_for_linux";
    outcome = {
      region = configuration (client {
        flavor = german;
      });
      absence = file_paths (client {
        flavor = german;
        node.adapters.teams_for_linux.region = null;
      });
    };
    expectation = {
      region = expected_configuration { spellCheckerLanguages = [ "de-DE" ]; };
      absence = [ ];
    };
  }
  {
    name = "an absence of notifications turns off the notifications of teams_for_linux";
    outcome = configuration (client {
      node.adapters.teams_for_linux.notifications = false;
    });
    expectation = expected_configuration { disableNotifications = true; };
  }
  {
    name = "a presence of notifications without a service retains teams_for_linux as it is";
    outcome = file_paths (client {
      node.adapters.teams_for_linux.notifications = true;
    });
    expectation = [ ];
  }
  {
    name = "a presence of notifications with a service sends them through electron";
    outcome =
      let
        outcome = adapter.implementation {
          settings = filling {
            type = adapter.settings;
            value.notifications = true;
          };
          dependencies = {
            desktop = null;
            theme = null;
            region = null;
            notifications.sender = "/usr/bin/notify-send";
            panels = { };
          };
        };
      in
      file_source configuration_path outcome.interface.realization.home;
    expectation = expected_configuration { notificationMethod = "electron"; };
  }
  {
    name = "a presence of notifications with a panel that serves them sends them through electron";
    outcome =
      let
        outcome = adapter.implementation {
          settings = filling {
            type = adapter.settings;
            value.notifications = true;
          };
          dependencies = {
            desktop = null;
            theme = null;
            region = null;
            notifications = null;
            panels.status_panel.notifications.sender = "/usr/bin/notify-send";
          };
        };
      in
      file_source configuration_path outcome.interface.realization.home;
    expectation = expected_configuration { notificationMethod = "electron"; };
  }
  {
    name = "teams_for_linux names its own package by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).package.pname;
    expectation = head (program_names homes);
  }
]
