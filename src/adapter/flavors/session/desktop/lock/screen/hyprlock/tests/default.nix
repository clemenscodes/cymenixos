{ cymenixos, platform, ... }:
let
  inherit (builtins)
    filter
    head
    match
    removeAttrs
    ;
  inherit (cymenixos)
    contribution
    filling
    ;
  fixture = import ../../../../../../tests/fixture {
    inherit cymenixos platform;
  };
  desktop = screen: {
    adapter = "hyprland";
    lock.screen = {
      adapter = "hyprlock";
    }
    // screen;
  };
  screen_instance =
    {
      screen ? { },
      extension ? { },
    }:
    fixture.instance {
      scope = "session";
      key = "desktop.lock.screen";
      flavor = fixture.desktop_flavor (desktop screen) // extension;
    };
  default_screen = screen_instance { };
  values = path: contribution.values path default_screen.contributions;
  inherit (fixture) program_name;
  lock_program =
    arguments:
    let
      programs = contribution.values [
        "programs"
      ] (screen_instance arguments).contributions;
      lock_presence = program: program.name == "lock-screen";
    in
    head (filter lock_presence programs);
  lock_text = arguments: (lock_program arguments).text;
  port_node = cymenixos.tree.nodes."flavors/session/desktop/lock/screen";
  hyprlock = port_node.adapters.hyprlock;
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  text_hyprlock = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  theme_interface =
    extension:
    (fixture.machine {
      flavor = fixture.desktop_flavor (desktop { }) // extension;
    }).outcome.interfaces.${theme_path} or null;
  configuration_pattern = ".*[|]\" \"(.*)\" > \"[$]configuration\"\n.*";
  configuration_text =
    {
      screen ? { },
      extension ? { },
    }:
    let
      screen_settings = screen.adapters.hyprlock or { };
      outcome = text_hyprlock.implementation {
        node = filling {
          type = port_node.port.settings;
          value = removeAttrs screen [ "adapters" ];
        };
        settings = filling {
          type = hyprlock.settings;
          value = screen_settings;
        };
        dependencies = {
          theme = theme_interface extension;
          directories = null;
        };
      };
      programs = contribution.values [ "programs" ] (
        fixture.implementation_values outcome
      );
      lock_presence = program: program.name == "lock-screen";
      lock = head (filter lock_presence programs);
    in
    head (match configuration_pattern lock.text);
  color_line =
    arguments:
    match ".*background [{][^}]*(color=[^\n]*)[^}]*[}].*" (
      configuration_text arguments
    );
  wallpaper_line =
    arguments: match ".*(wallpapers=[^\n]*).*" (lock_text arguments);
  theme.appearance.theme.adapter = "catppuccin";
  inherit (default_screen.interface) command;
  command_pattern = "/nix/store/[a-z0-9]+-lock-screen/bin/lock-screen";
  stack_key = "flavors.(flavor).security.authentication.stack";
  service_summary = service: { inherit (service) name session; };
  stack_work = fixture.receiver_work stack_key default_screen.records;
  palette_exception.appearance.theme.palette.background = "#102030";
  avatar_pattern = ".*image [{][^}]*path=/avatar[.]png[^}]*border_color=rgb[(]8aadf4[)].*";
in
[
  {
    name = "hyprlock places no file in the home, since its program locks with its configuration";
    outcome = values [ "files" ];
    expectation = [ ];
  }
  {
    name = "hyprlock installs hyprlock and the program that locks";
    outcome = map program_name (values [ "programs" ]);
    expectation = [
      "hyprlock"
      "lock-screen"
    ];
  }
  {
    name = "the interface of hyprlock names the program that locks the screen";
    outcome = match command_pattern command;
    expectation = [ ];
  }
  {
    name = "hyprlock unlocks through a service of the stack that opens no session";
    outcome = map service_summary stack_work.services;
    expectation = [
      {
        name = "hyprlock";
        session = null;
      }
    ];
  }
  {
    name = "hyprlock frames the avatar of the person in the accent above the field";
    outcome =
      match avatar_pattern (configuration_text {
        screen.adapters.hyprlock.avatar = "/avatar.png";
      }) != null;
    expectation = true;
  }
  {
    name = "hyprlock shows no picture without an avatar";
    outcome = match ".*image [{].*" (configuration_text { });
    expectation = null;
  }
  {
    name = "hyprlock shows black without a theme";
    outcome = color_line { };
    expectation = [ "color=rgb(000000)" ];
  }
  {
    name = "hyprlock shows the background of the palette of the theme";
    outcome = color_line { extension = theme; };
    expectation = [ "color=rgb(24273a)" ];
  }
  {
    name = "an exception of the palette at the node wins over the theme";
    outcome = color_line {
      screen = palette_exception;
      extension = theme;
    };
    expectation = [ "color=rgb(102030)" ];
  }
  {
    name = "hyprlock takes its wallpaper from the directory wallpapers of the person";
    outcome = wallpaper_line { };
    expectation = [ "wallpapers=\"Pictures/wallpaper\"" ];
  }
]
