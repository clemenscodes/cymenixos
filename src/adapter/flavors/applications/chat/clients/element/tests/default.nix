{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling;
  inherit (builtins) head match toJSON;
  inherit (cymenixos.packages) writeText;
  inherit (fixture)
    entry_paths
    file_source
    instance
    program_names
    ;
  adapter =
    cymenixos.tree.nodes."flavors/applications/chat/clients".adapters.element;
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
        };
      };
      program = head (
        cymenixos.linux.field_values [ "programs" ] outcome.interface.realization.home
      );
    in
    match wayland_pattern (program.installPhase or "") != null;
  client =
    {
      flavor ? { },
      node ? { },
    }:
    instance {
      applications.chat.clients = {
        adapter = [ "element" ];
      }
      // node;
      inherit flavor;
      key = "chat.clients.adapters.element";
    };
  default_assembly = client { };
  configuration_path = ".config/Element/config.json";
  catppuccin.appearance.theme.adapter = "catppuccin";
  german.region = {
    adapter = "glibc";
    language = "de_DE.UTF-8";
  };
  themed_assembly = client { flavor = catppuccin; };
  configuration =
    assembly: file_source configuration_path assembly.realization.home;
  expected_configuration =
    value: "${writeText "element-config.json" (toJSON value)}";
  file_paths = assembly: entry_paths "files" assembly.realization.home;
  installation =
    assembly:
    (head (cymenixos.linux.field_values [ "programs" ] assembly.realization.home))
    .installPhase;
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
    name = "a flavor with element assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "element installs element-desktop for its user";
    outcome = program_names homes;
    expectation = [ "element-desktop" ];
  }
  {
    name = "element retains its configuration";
    outcome = persistent_paths;
    expectation = [ ".config/Element" ];
  }
  {
    name = "element names its command, desktop entry and links";
    outcome = interface;
    expectation = {
      aliases = { };
      application = {
        command = "element-desktop";
        media_types = [
          "x-scheme-handler/element"
          "x-scheme-handler/io.element.desktop"
        ];
      };
    };
  }
  {
    name = "element offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "element-desktop";
        desktop_entry = "element-desktop.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "element on a desktop of Wayland runs as a client of Wayland";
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
    name = "the arguments and the features of element reach its command line";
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
          };
        };
        program = head (
          cymenixos.linux.field_values [ "programs" ] outcome.interface.realization.home
        );
      in
      match ".*--hidden --enable-features=WebRTCPipeWireCapturer.*" (
        program.installPhase or ""
      ) != null;
    expectation = true;
  }
  {
    name = "element writes no configuration without a theme and a region";
    outcome = file_paths default_assembly;
    expectation = [ ];
  }
  {
    name = "the theme of its user reaches the configuration of element";
    outcome = file_paths themed_assembly;
    expectation = [ configuration_path ];
  }
  {
    name = "an exception of the accent changes the colors of element";
    outcome =
      configuration themed_assembly == configuration (client {
        flavor = catppuccin;
        node.adapters.element.appearance.theme.palette.accent = "#ed8796";
      });
    expectation = false;
  }
  {
    name = "a dark theme of its user makes element dark";
    outcome = {
      dark = dark_presence themed_assembly;
      plain = dark_presence default_assembly;
    };
    expectation = {
      dark = true;
      plain = false;
    };
  }
  {
    name = "an absence of the theme in its exception retains the look of element";
    outcome = file_paths (client {
      flavor = catppuccin;
      node.adapters.element.appearance.theme = null;
    });
    expectation = [ ];
  }
  {
    name = "the region of its user reaches the configuration of element";
    outcome = {
      region = configuration (client {
        flavor = german;
      });
      absence = file_paths (client {
        flavor = german;
        node.adapters.element.region = null;
      });
    };
    expectation = {
      region = expected_configuration { setting_defaults.language = "de-DE"; };
      absence = [ ];
    };
  }
  {
    name = "element names its own package by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).package.pname;
    expectation = head (program_names homes);
  }
]
