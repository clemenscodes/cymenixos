{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    filter
    head
    match
    removeAttrs
    ;
  inherit (cymenixos)
    filling
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        channel: structure:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) (realization.${channel} or [ ]);
    in
    channel_values "authentication" cymenixos.linux.structures.channels.authentication
    ++ channel_values "home" cymenixos.linux.structures.channels.home;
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
  values =
    path: cymenixos.linux.field_values path (offered_values default_screen);
  inherit (fixture) program_name;
  lock_program =
    arguments:
    let
      programs = cymenixos.linux.field_values [
        "programs"
      ] (offered_values (screen_instance arguments));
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
  appearance_path = "preferences.alice.flavors.console.appearance";
  appearance_interface =
    name: extension:
    (fixture.machine {
      flavor = fixture.desktop_flavor (desktop { }) // extension;
    }).outcome.interfaces."${appearance_path}.${name}" or null;
  configuration_pattern = ".*[|]\" \"(.*)\" > \"[$]configuration\"\n.*";
  configuration_text =
    {
      screen ? { },
      extension ? { },
      region ? null,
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
          theme = appearance_interface "theme" extension;
          fonts.text = appearance_interface "fonts.text" extension;
          directories = null;
          inherit region;
        };
      };
      programs = cymenixos.linux.field_values [ "programs" ] (
        outcome.interface.realization.authentication
        ++ outcome.interface.realization.home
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
  grace_line = arguments: match ".*(--grace [0-9]+).*" (lock_text arguments);
  configuration_line =
    pattern: arguments:
    match ".*\n  (${pattern}=[^\n]*)\n.*" (configuration_text arguments);
  label_presence =
    text: arguments:
    match ".*label [{][^}]*text=${text}[^}]*[}].*" (configuration_text arguments)
    != null;
  default_line = pattern: configuration_line pattern { };
  declared_line =
    pattern: configuration_line pattern { screen = declared_screen; };
  declared_label = text: label_presence text { screen = declared_screen; };
  text_font.appearance.fonts.text.adapter = "iosevka_nerd_font";
  text_font_size = (appearance_interface "fonts.text" text_font).size;
  declared_screen = {
    clock.size = 90;
    date = {
      format = "%A, %d %B %Y";
      size = 25;
    };
    keyboard_layout.size = 25;
    placeholder = {
      text = "Logged in as ";
      account_name = true;
    };
    cursor = false;
    adapters.hyprlock = {
      background.blur.passes = 2;
      input_field = {
        size = {
          width = 300;
          height = 60;
        };
        outline.thickness = 2;
        dots = {
          size = 20;
          spacing = 30;
        };
        fade = false;
        attempt_count = true;
      };
    };
  };
  theme.appearance.theme.adapter = "catppuccin";
  error_variant = stated_error: stated_error.variant;
  screen_errors =
    screen: map error_variant (screen_instance { inherit screen; }).errors;
  inherit (default_screen.interface) command;
  command_pattern = "/nix/store/[a-z0-9]+-lock-screen/bin/lock-screen";
  service_summary = service: { inherit (service) name session; };
  stack_work = cymenixos.filling {
    type = cymenixos.linux.structures.channels.authentication;
    value = head default_screen.realization.authentication;
  };
  palette_exception.appearance.theme.palette.background = "#102030";
  avatar_pattern =
    ".*image [{][^}]*path=/avatar[.]png\n  size=100\n"
    + "[^}]*border_color=rgb[(]808080[)].*";
  catppuccin_colors = [
    "24273a"
    "cad3f5"
    "8aadf4"
    "363a4f"
    "ed8796"
    "eed49f"
  ];
  catppuccin_presence = text: color: match ".*${color}.*" text != null;
  region_interface = {
    language = {
      locale = "en_US.UTF-8";
      tag = "en-US";
      code = "en";
    };
    formats = {
      time = "en_US.UTF-8";
      numerals = "en_US.UTF-8";
      currency = "en_US.UTF-8";
      measurement = "en_US.UTF-8";
      paper = "en_US.UTF-8";
      collation = "en_US.UTF-8";
      address = "en_US.UTF-8";
      telephone = "en_US.UTF-8";
      names = "en_US.UTF-8";
    };
    fallback_languages = [ ];
    time_zone = "America/New_York";
    clock = {
      hour_cycle = "twelve_hour_cycle";
      patterns = {
        date = "%m/%d/%Y";
        time = null;
      };
    };
  };
  region_label =
    text: screen:
    label_presence text {
      inherit screen;
      region = region_interface;
    };
  dated_screen = {
    clock = { };
    date = { };
  };
  font_size_line =
    arguments:
    match ".*label [{][^}]*text=[$]TIME\n[^}]*(font_size=[0-9]+)[^}]*[}].*" (
      configuration_text arguments
    );
in
[
  {
    name = "hyprlock writes no file in the home, since its program locks with its configuration";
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
    name = "hyprlock frames the avatar of the account in the accent above the field";
    outcome =
      match avatar_pattern (configuration_text {
        screen.adapters.hyprlock.avatar = {
          path = "/avatar.png";
          size = 100;
        };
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
    name = "hyprlock borrows no color of Catppuccin without a theme";
    outcome = map (catppuccin_presence (configuration_text {
      screen = declared_screen;
    })) catppuccin_colors;
    expectation = map (_: false) catppuccin_colors;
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
    name = "hyprlock shows black where its exception declines the theme";
    outcome = color_line {
      screen.appearance.theme = null;
      extension = theme;
    };
    expectation = [ "color=rgb(000000)" ];
  }
  {
    name = "hyprlock shows no wallpaper by default";
    outcome = wallpaper_line { };
    expectation = [ "wallpapers=\"\"" ];
  }
  {
    name = "hyprlock takes a random wallpaper from the directory wallpapers where stated";
    outcome = wallpaper_line {
      screen.background.picture = "random_wallpaper";
    };
    expectation = [ "wallpapers=\"Pictures/wallpaper\"" ];
  }
  {
    name = "hyprlock asks for the password at once by default and after the grace where stated";
    outcome = map grace_line [
      { }
      { screen.grace.milliseconds = 5000; }
    ];
    expectation = [
      [ "--grace 0" ]
      [ "--grace 5" ]
    ];
  }
  {
    name = "a grace of hyprlock that is no whole second is an error of the adapter for every user";
    outcome = map screen_errors [
      { grace.milliseconds = 1500; }
      { grace.milliseconds = 2000; }
    ];
    expectation = [
      [
        "type_mismatch"
        "type_mismatch"
      ]
      [ ]
    ];
  }
  {
    name = "hyprlock doubles a hash of the placeholder and the date, so hyprlang reads no comment";
    outcome = {
      placeholder = configuration_line "placeholder_text" {
        screen.placeholder.text = "Lock #1";
      };
      date = label_presence "cmd[[]update:60000[]] [^ ]*/bin/date '[+]##%V'" {
        screen.date.format = "#%V";
      };
    };
    expectation = {
      placeholder = [
        "placeholder_text=<span foreground=\"##ffffff\"><i>Lock ##1</i></span>"
      ];
      date = true;
    };
  }
  {
    name = "hyprlock retains the defaults of hyprlock where nothing is stated";
    outcome = map default_line [
      "hide_cursor"
      "size"
      "dots_size"
      "font_family"
      "fade_on_empty"
      "placeholder_text"
      "fail_text"
      "outline_thickness"
      "dots_spacing"
      "blur_passes"
    ];
    expectation = [
      [ "hide_cursor=false" ]
      [ "size=400, 90" ]
      [ "dots_size=0.25" ]
      [ "font_family=Sans" ]
      [ "fade_on_empty=true" ]
      [ "placeholder_text=<i>Input Password</i>" ]
      [ "fail_text=<i>$FAIL</i>" ]
      [ "outline_thickness=4" ]
      [ "dots_spacing=0.20" ]
      [ "blur_passes=0" ]
    ];
  }
  {
    name = "hyprlock shows no clock, no date and no layout of the keyboard by default";
    outcome = match ".*label [{].*" (configuration_text { });
    expectation = null;
  }
  {
    name = "hyprlock shows the clock, the date and the layout where stated";
    outcome = map declared_label [
      "[$]TIME"
      "cmd[[]update:60000[]] [^ ]*/bin/date '[+]%A, %d %B %Y'"
      "Layout: [$]LAYOUT"
    ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "the declared settings of hyprlock reach its configuration";
    outcome = map declared_line [
      "hide_cursor"
      "size"
      "dots_size"
      "dots_spacing"
      "outline_thickness"
      "blur_passes"
      "fade_on_empty"
      "placeholder_text"
      "fail_text"
    ];
    expectation = [
      [ "hide_cursor=true" ]
      [ "size=300, 60" ]
      [ "dots_size=0.20" ]
      [ "dots_spacing=0.30" ]
      [ "outline_thickness=2" ]
      [ "blur_passes=2" ]
      [ "fade_on_empty=false" ]
      [
        (
          "placeholder_text=<span foreground=\"##ffffff\"><i>Logged in as </i>"
          + "<span foreground=\"##808080\">$USER</span></span>"
        )
      ]
      [ "fail_text=<i>$FAIL <b>($ATTEMPTS)</b></i>" ]
    ];
  }
  {
    name = "hyprlock writes its labels in the size of the font of text, and 16 without one";
    outcome = map font_size_line [
      { screen.clock = { }; }
      {
        screen.clock = { };
        extension = text_font;
      }
    ];
    expectation = [
      [ "font_size=16" ]
      [ "font_size=${toString text_font_size}" ]
    ];
  }
  {
    name = "a stated size of a label and the exception of the font win over the font of text";
    outcome = map font_size_line [
      {
        screen.clock.size = 90;
        extension = text_font;
      }
      {
        screen = {
          clock = { };
          appearance.fonts.text.size = 30;
        };
        extension = text_font;
      }
    ];
    expectation = [
      [ "font_size=90" ]
      [ "font_size=30" ]
    ];
  }
  {
    name = "hyprlock shows the date of the locale and a clock of 24 hours without a region";
    outcome = map (text: label_presence text { screen = dated_screen; }) [
      "[$]TIME\n"
      "cmd[[]update:60000[]] [^ ]*/bin/date '?[+]%x'?"
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "hyprlock follows the time format, the date pattern and the hour cycle of the region";
    outcome = map (text: region_label text dated_screen) [
      "[$]TIME12"
      "cmd[[]update:60000[]] LC_TIME='?en_US[.]UTF-8'? [^ ]*/bin/date '?[+]%m/%d/%Y'?"
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "hyprlock shows the time pattern of the region through date where it states one";
    outcome =
      label_presence
        "cmd[[]update:1000[]] LC_TIME='?en_US[.]UTF-8'? [^ ]*/bin/date '?[+]%H[.]%M'?"
        {
          screen = dated_screen;
          region = region_interface // {
            clock = region_interface.clock // {
              patterns = region_interface.clock.patterns // {
                time = "%H.%M";
              };
            };
          };
        };
    expectation = true;
  }
  {
    name = "a stated format of the date wins over the pattern of the region";
    outcome =
      region_label
        "cmd[[]update:60000[]] LC_TIME='?en_US[.]UTF-8'? [^ ]*/bin/date '?[+]%A'?"
        {
          date.format = "%A";
        };
    expectation = true;
  }
  {
    name = "an exception of the region at the node wins over the region";
    outcome =
      region_label
        "cmd[[]update:60000[]] LC_TIME='?de_DE[.]UTF-8'? [^ ]*/bin/date '?[+]%x'?"
        {
          date = { };
          region = {
            formats.time = "de_DE.UTF-8";
            clock.patterns.date = "%x";
          };
        };
    expectation = true;
  }
  {
    name = "hyprlock reads no region where its exception declines it";
    outcome = map (text: region_label text (dated_screen // { region = null; })) [
      "[$]TIME\n"
      "cmd[[]update:60000[]] [^ ]*/bin/date '?[+]%x'?"
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "an exception of the region without a region is an error of the adapter";
    outcome =
      map error_variant
        (text_hyprlock.implementation {
          node = filling {
            type = port_node.port.settings;
            value.region.time_zone = "Europe/Berlin";
          };
          settings = filling {
            type = hyprlock.settings;
            value = { };
          };
          dependencies = {
            theme = null;
            fonts.text = null;
            directories = null;
            region = null;
          };
        }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "hyprlock writes in the family of the font of text of the appearance";
    outcome = configuration_line "font_family" { extension = text_font; };
    expectation = [ "font_family=Iosevka Nerd Font" ];
  }
  {
    name = "hyprlock writes in its own family where its exception declines the font of text";
    outcome = configuration_line "font_family" {
      screen.appearance.fonts.text = null;
      extension = text_font;
    };
    expectation = [ "font_family=Sans" ];
  }
  {
    name = "hyprlock reads the directories of the account for its wallpapers where there are some";
    outcome = {
      inherit (hyprlock.dependencies.directories) variant;
      inherit (hyprlock.dependencies.directories.element.port) key;
    };
    expectation = {
      variant = "option";
      key = "flavors.(flavor).applications.files.directories";
    };
  }
]
