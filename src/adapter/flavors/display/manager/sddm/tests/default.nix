{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    fromJSON
    head
    match
    toJSON
    ;
  inherit (cymenixos)
    filling
    type
    ;
  lib = {
    inherit (cymenixos.packages.lib)
      boolToString
      filterAttrs
      mapNullable
      optional
      optionalAttrs
      ;
  };
  catppuccin_package = {
    type = "derivation";
    override =
      arguments:
      let
        font = arguments.font or "";
        size = arguments.fontSize or "";
      in
      "/catppuccin-sddm-${arguments.flavor}-${arguments.accent}${font}${size}";
  };
  sddm_package = {
    type = "derivation";
    override = _: "/sddm";
    unwrapped = "/sddm-unwrapped";
  };
  packages = {
    inherit lib;
    catppuccin-sddm = catppuccin_package;
    coreutils = "/coreutils";
    formats.ini = _: {
      generate = _: toJSON;
    };
    kdePackages.sddm = sddm_package;
    weston = "/weston";
    xorg.xorgserver = "/xorg-server";
  };
  sddm = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  fill =
    value:
    filling {
      type = sddm.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = sddm.settings;
        inherit value;
      }
    );
  login_actions = {
    lock = "/session-lock";
    suspension = "/session-suspension";
    shutdown = "/session-shutdown";
    restart = "/session-restart";
    hibernation = "/session-hibernation";
    logout = "/session-logout";
  };
  inherit (cymenixos.tree.ports.flavors) input;
  memory_absence = {
    account = null;
    session = null;
  };
  appearance_absence = {
    theme = { };
    cursor = { };
    fonts.text = { };
  };
  input_exception_absence = {
    keyboard = { };
    pointer = { };
  };
  node = {
    automatic_login = null;
    memory = memory_absence;
    appearance = appearance_absence;
    input = input_exception_absence;
  };
  memory_node = node // {
    memory = {
      account = false;
      session = true;
    };
  };
  user_map = value: if value == null then { } else { alice = value; };
  input_maps = input: {
    keyboard = user_map input.keyboard;
    pointer = user_map input.pointer;
  };
  input_absence = {
    keyboard = null;
    pointer = null;
  };
  sessions = {
    hyprland.start.command = "/usr/bin/Hyprland";
    bare.start.command = "/usr/bin/bare";
  };
  session_offers = [
    {
      path = [ "sessions" ];
      entry_names = { };
      value = {
        command = "/usr/bin/Hyprland";
        desktop_entry = "hyprland.desktop";
      };
    }
  ];
  appearance_dependencies = {
    theme = { };
    cursor = { };
    fonts.text = { };
  };
  macchiato_theme = {
    name = "Catppuccin Macchiato";
    mode = "dark_mode";
    palette = {
      background = "#24273a";
      accent = "#8aadf4";
    };
  };
  foreign_theme = {
    name = "Night";
    mode = "light_mode";
    palette = {
      background = "#fafafa";
      accent = "#d02040";
    };
  };
  bibata_cursor = {
    name = "Bibata-Modern-Classic";
    size = 16;
    package = "/bibata-cursors";
  };
  iosevka_font = {
    family = "Iosevka Nerd Font";
    size = 12;
    package = "/iosevka";
  };
  appearance_dependencies_stated = {
    theme.alice = macchiato_theme;
    cursor.alice = bibata_cursor;
    fonts.text.alice = iosevka_font;
  };
  appearance_dependencies_differing = appearance_dependencies_stated // {
    cursor = {
      alice = bibata_cursor;
      bob = bibata_cursor // {
        name = "Bibata-Modern-Ice";
      };
    };
  };
  appearance_yielded =
    appearance: exception: value:
    sddm.implementation {
      node = node // {
        appearance = appearance_absence // exception;
      };
      settings = fill (
        value
        // {
          appearance = appearance_absence // exception;
          inherit (node) input;
        }
      );
      dependencies = {
        login.actions = login_actions;
        inherit sessions;
        realizations = {
          applications = session_offers;
          userland = [ userland_offer ];
          locale = [ ];
        };
      }
      // input_maps input_absence
      // appearance;
    };
  appearance_root_work =
    appearance: exception: value:
    outcome_value (appearance_yielded appearance exception value) root_channel;
  appearance_theme =
    appearance: exception: value:
    let
      stated_root_work = appearance_root_work appearance exception value;
    in
    (fromJSON (head stated_root_work.configuration_files).source).Theme;
  stated_theme = appearance_theme appearance_dependencies_stated { } { };
  input_yielded =
    input: actions: stated_node: value:
    sddm.implementation {
      node = stated_node;
      settings = fill (value // { inherit (stated_node) appearance input; });
      dependencies = {
        inherit sessions;
        realizations = {
          applications = session_offers;
          userland = [ userland_offer ];
          locale = [
            {
              path = [ "locale" ];
              entry_names = { };
              value.session_variables = [
                {
                  name = "LANG";
                  value = "de_DE.UTF-8";
                }
                {
                  name = "LOCALE_ARCHIVE";
                  value = "/usr/lib/locale/locale-archive";
                }
              ];
            }
          ];
        };
        login = { inherit actions; };
      }
      // appearance_dependencies
      // input_maps input;
    };
  yielded = input_yielded input_absence;
  outcome = yielded login_actions node;
  action_errors = (yielded null node { }).errors;
  outcome_value =
    stated_outcome: channel: head stated_outcome.interface.realization.${channel};
  offer_value = value: outcome_value (outcome value);
  root_channel = "root";
  root_work = value: offer_value value root_channel;
  configuration_files = value: (root_work value).configuration_files;
  configuration_text = value: (head (configuration_files value)).source;
  configuration = value: fromJSON (configuration_text value);
  compositor_pattern = "/weston/bin/weston --shell=kiosk --config=.*";
  compositor_command = (configuration wayland_login).Wayland.CompositorCommand;
  compositor_configuration = exception_configuration { };
  exception_configuration =
    exception: input:
    let
      exception_node = node // {
        input = input_exception_absence // exception;
      };
      input_outcome = input_yielded input login_actions exception_node wayland_login;
      input_root_work = outcome_value input_outcome root_channel;
      input_text = (head input_root_work.configuration_files).source;
      command = (fromJSON input_text).Wayland.CompositorCommand;
    in
    fromJSON (head (match ".* --config=(.*)" command));
  german_input = {
    keyboard = {
      model = "pc105";
      layout = "de";
      variant = "nodeadkeys";
      options = [
        "ctrl:nocaps"
        "compose:ralt"
      ];
      repetition = {
        delay = 300;
        rate = 50;
      };
    };
    pointer = {
      acceleration = "flat_profile";
      natural_scrolling = true;
      tapping = true;
      handedness = "left_hand";
      typing.suppression = false;
      middle_button.emulation = true;
      click.method = "finger_count";
    };
  };
  open_input = {
    keyboard = {
      model = null;
      layout = "us";
      variant = null;
      options = [ ];
      repetition = null;
    };
    pointer = {
      acceleration = null;
      natural_scrolling = null;
      tapping = null;
      handedness = null;
      typing.suppression = null;
      middle_button.emulation = null;
      click.method = null;
    };
  };
  account_range.accounts.identifiers = {
    minimum = 1000;
    maximum = 30000;
  };
  wayland_login = {
    server = "wayland";
    high_density = true;
  };
  login_node = node // {
    automatic_login = {
      account = "alice";
      session = "hyprland";
      repetition = true;
    };
  };
  unknown_login_node = login_node // {
    automatic_login = login_node.automatic_login // {
      session = "sway";
    };
  };
  unknown_login_outcome = yielded login_actions unknown_login_node { };
  bare_login_node = login_node // {
    automatic_login = login_node.automatic_login // {
      session = "bare";
    };
  };
  bare_login_outcome = yielded login_actions bare_login_node { };
  login_outcome = yielded login_actions login_node wayland_login;
  login_root_work = outcome_value login_outcome root_channel;
  login_configuration = fromJSON (head login_root_work.configuration_files)
    .source;
  x11_login.server = "x11";
  service_key = "services";
  stack_key = "authentication";
  service_names =
    value: map (service: service.name) (offer_value value service_key).services;
  stack_services = (offer_value { } stack_key).services;
  service_name = service: service.name;
  stack_service_names = map service_name stack_services;
  service_admission = service: {
    inherit (service) name;
    admission = service.admission or { };
  };
  stack_admissions = map service_admission stack_services;
  userland_offer = {
    path = [ "userland" ];
    entry_names = { };
    value.shell.refusal = "/usr/bin/nologin";
  };
in
[
  {
    name = "SDDM serves Wayland at the normal density by default";
    outcome = {
      inherit (fill { }) server high_density;
    };
    expectation = {
      server = "wayland";
      high_density = false;
    };
  }
  {
    name = "the greeter leaves its keyboard and its pointer to Weston by default";
    outcome = compositor_configuration input_absence;
    expectation = { };
  }
  {
    name = "the greeter types and points as the input of the flavor states";
    outcome = compositor_configuration german_input;
    expectation = {
      keyboard = {
        keymap_model = "pc105";
        keymap_layout = "de";
        keymap_variant = "nodeadkeys";
        keymap_options = "ctrl:nocaps,compose:ralt";
        repeat-delay = 300;
        repeat-rate = 50;
      };
      libinput = {
        enable-tap = "true";
        left-handed = "true";
        disable-while-typing = "false";
        middle-button-emulation = "true";
        accel-profile = "flat";
        natural-scroll = "true";
      };
    };
  }
  {
    name = "an exception of the input overrides the model and the options of the greeter";
    outcome =
      (exception_configuration {
        keyboard = {
          model = "pc104";
          options = [ "terminate:ctrl_alt_bksp" ];
        };
      } german_input).keyboard;
    expectation = {
      keymap_model = "pc104";
      keymap_layout = "de";
      keymap_variant = "nodeadkeys";
      keymap_options = "terminate:ctrl_alt_bksp";
      repeat-delay = 300;
      repeat-rate = 50;
    };
  }
  {
    name = "an exception that declines the keyboard and the pointer leaves them to Weston";
    outcome = exception_configuration {
      keyboard = null;
      pointer = null;
    } german_input;
    expectation = { };
  }
  {
    name = "an exception of the keyboard without a keyboard of the flavor is an error";
    outcome =
      let
        exception_node = node // {
          input = input_exception_absence // {
            keyboard.model = "pc104";
          };
        };
        exception_outcome =
          input_yielded input_absence login_actions exception_node
            { };
      in
      map (concern_error: concern_error.variant) exception_outcome.errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "an input that leaves its values open leaves them to Weston";
    outcome = compositor_configuration open_input;
    expectation = {
      keyboard.keymap_layout = "us";
    };
  }
  {
    name = "SDDM lists every account by default";
    outcome = (configuration { }).Users;
    expectation = {
      HideShells = "/usr/bin/nologin";
    };
  }
  {
    name = "a stated memory of the port reaches the accounts of SDDM";
    outcome =
      let
        memory_outcome = yielded login_actions memory_node { };
        memory_root_work = outcome_value memory_outcome root_channel;
        memory_text = (head memory_root_work.configuration_files).source;
      in
      (fromJSON memory_text).Users;
    expectation = {
      HideShells = "/usr/bin/nologin";
      RememberLastUser = "false";
      RememberLastSession = "true";
    };
  }
  {
    name = "the range of the identifiers of the accounts reaches SDDM";
    outcome = (configuration account_range).Users;
    expectation = {
      HideShells = "/usr/bin/nologin";
      MinimumUid = 1000;
      MaximumUid = 30000;
    };
  }
  {
    name = "the keyboard of the greeter is no setting of SDDM but of the input";
    outcome = errors { keyboard.layout = "de"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "SDDM reads the keyboard and the pointer of its flavor where it has them";
    outcome = {
      keyboard = sddm.dependencies.keyboard == type.map (type.adapter input.keyboard);
      pointer = sddm.dependencies.pointer == type.map (type.adapter input.pointer);
    };
    expectation = {
      keyboard = true;
      pointer = true;
    };
  }
  {
    name =
      "SDDM offers the services, the bus, the authentication, the root and the probes"
      + " of linux";
    outcome = sddm.realizations;
    expectation = [
      service_key
      "bus"
      stack_key
      root_channel
      "probes"
    ];
  }
  {
    name = "SDDM runs as one service of the init";
    outcome = service_names { };
    expectation = [ "sddm" ];
  }
  {
    name =
      "SDDM registers the service of its login, its greeter and its"
      + " automatic login";
    outcome = stack_service_names;
    expectation = [
      "sddm"
      "sddm-greeter"
      "sddm-autologin"
    ];
  }
  {
    name = "the greeter admits sddm alone and the automatic login every account";
    outcome = stack_admissions;
    expectation = [
      {
        name = "sddm";
        admission = { };
      }
      {
        name = "sddm-greeter";
        admission = {
          rule = "passage";
          accounts = [ "sddm" ];
        };
      }
      {
        name = "sddm-autologin";
        admission.rule = "passage";
      }
    ];
  }
  {
    name = "SDDM retains a home and an account of its own";
    outcome = (root_work { }).service_accounts;
    expectation = [
      {
        name = "sddm";
        home = "/var/lib/sddm";
      }
    ];
  }
  {
    name = "SDDM creates its state directory in an invocation of the transition";
    outcome =
      map (invocation: baseNameOf invocation.program)
        (root_work { }).phases.transition;
    expectation = [ "install" ];
  }
  {
    name = "the configuration of SDDM for X11 has the sessions of X11";
    outcome = (configuration x11_login).X11;
    expectation = {
      EnableHiDPI = "false";
      ServerPath = "/xorg-server/bin/X";
      SessionDir = "/usr/share/xsessions";
    };
  }
  {
    name = "the configuration of SDDM for Wayland has the sessions of Wayland";
    outcome = (configuration wayland_login).Wayland.SessionDir;
    expectation = "/usr/share/wayland-sessions";
  }
  {
    name = "the high density of the pixels reaches the section of the server";
    outcome = (configuration wayland_login).Wayland.EnableHiDPI;
    expectation = "true";
  }
  {
    name = "a server for X11 leaves the section of Wayland out";
    outcome = attrNames (configuration x11_login);
    expectation = [
      "General"
      "Theme"
      "Users"
      "X11"
    ];
  }
  {
    name = "an automatic login states its account, its desktop entry and its repetition";
    outcome = login_configuration.Autologin;
    expectation = {
      User = "alice";
      Session = "hyprland.desktop";
      Relogin = "true";
    };
  }
  {
    name = "SDDM without an automatic login states none";
    outcome = (configuration { }) ? Autologin;
    expectation = false;
  }
  {
    name = "the compositor of the greeter on Wayland is a kiosk of Weston";
    outcome = match compositor_pattern compositor_command != null;
    expectation = true;
  }
  {
    name = "a server that is neither X11 nor Wayland is a mismatch";
    outcome = errors { server = "mir"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the automatic login is no setting of SDDM but of its port";
    outcome = errors { automatic_login.account = "alice"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "SDDM depends on the login of its flavor";
    outcome = sddm.dependencies.login.port.key;
    expectation = "flavors.(flavor).session.login";
  }
  {
    name = "SDDM depends on the userland of its flavor";
    outcome = sddm.dependencies.userland.port.key;
    expectation = "flavors.(flavor).base.userland";
  }
  {
    name = "SDDM hides every account whose shell is the refusal of the userland";
    outcome = (configuration { }).Users.HideShells;
    expectation = "/usr/bin/nologin";
  }
  {
    name = "SDDM halts and reboots through the actions of the login";
    outcome = {
      inherit ((configuration { }).General) HaltCommand RebootCommand;
    };
    expectation = {
      HaltCommand = "/session-shutdown";
      RebootCommand = "/session-restart";
    };
  }
  {
    name = "a login without actions is an error at the adapter of SDDM";
    outcome = map (action_error: {
      inherit (action_error) variant path;
    }) action_errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "adapter" ];
      }
    ];
  }
  {
    name = "a login without actions leaves SDDM without realizations";
    outcome = (yielded null node { }) ? interface;
    expectation = false;
  }
  {
    name = "a high density of the pixels is a boolean, never a text";
    outcome = errors { high_density = "huge"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "SDDM runs its display server from the store, so the greeter lists no session of it";
    outcome = map (value: (root_work value).programs) [
      { }
      x11_login
    ];
    expectation = [
      [ "/sddm" ]
      [ "/sddm" ]
    ];
  }
  {
    name = "SDDM takes the variables of the locale of its flavor";
    outcome =
      let
        init = offer_value { } service_key;
      in
      (head init.services).invocation.environment;
    expectation = {
      LANG = "de_DE.UTF-8";
      LOCALE_ARCHIVE = "/usr/lib/locale/locale-archive";
    };
  }
  {
    name = "an automatic login into a session the flavor lacks is an error";
    outcome = map (session_error: {
      inherit (session_error) variant path;
    }) unknown_login_outcome.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "automatic_login"
          "session"
        ];
      }
    ];
  }
  {
    name =
      "an automatic login into a session that offers Linux no desktop entry is an error"
      + " and states no login";
    outcome =
      let
        bare_root_work = outcome_value bare_login_outcome root_channel;
        bare_text = (head bare_root_work.configuration_files).source;
      in
      {
        errors = map cymenixos.error.description bare_login_outcome.errors;
        login = (fromJSON bare_text) ? Autologin;
      };
    expectation = {
      errors = [
        (
          "automatic_login.session: expected a session with a desktop entry, "
          + "found bare without one"
        )
      ];
      login = false;
    };
  }
  {
    name = "an automatic login into a session the flavor lacks states no login";
    outcome =
      let
        unknown_root_work = outcome_value unknown_login_outcome root_channel;
        unknown_text = (head unknown_root_work.configuration_files).source;
      in
      (fromJSON unknown_text) ? Autologin;
    expectation = false;
  }
  {
    name = "SDDM retains its own theme, cursor and font without the appearance";
    outcome = (configuration { }).Theme;
    expectation = {
      Current = "";
      FacesDir = "/usr/share/sddm/faces";
      ThemeDir = "/usr/share/sddm/themes";
    };
  }
  {
    name = "the cursor and the font of text of the flavor reach the theme of SDDM";
    outcome = {
      inherit (stated_theme) CursorTheme CursorSize Font;
    };
    expectation = {
      CursorTheme = "Bibata-Modern-Classic";
      CursorSize = 16;
      Font = "Iosevka Nerd Font,12";
    };
  }
  {
    name = "a theme of Catppuccin selects the greeter of its variant and its accent";
    outcome = stated_theme.Current;
    expectation = "catppuccin-macchiato-blue";
  }
  {
    name = "a theme the greeters do not name selects no greeter, so SDDM retains its own";
    outcome =
      (appearance_theme (
        appearance_dependencies_stated // { theme.alice = foreign_theme; }
      ) { } { }).Current;
    expectation = "";
  }
  {
    name = "a greeter declared by the name of the theme selects its accent nearest to the palette";
    outcome =
      (appearance_theme
        (appearance_dependencies_stated // { theme.alice = foreign_theme; })
        { }
        {
          theme.greeters.Night = {
            directory_prefix = "night";
            package_flavor = "latte";
            accents = {
              red = "#d02040";
              blue = "#2040d0";
            };
          };
        }
      ).Current;
    expectation = "night-red";
  }
  {
    name = "the greeter of Catppuccin and the cursor reach the programs of the root";
    outcome =
      (appearance_root_work appearance_dependencies_stated { } { }).programs;
    expectation = [
      "/sddm"
      "/catppuccin-sddm-macchiato-blueIosevka Nerd Font12"
      "/bibata-cursors"
    ];
  }
  {
    name = "the greeter of Catppuccin retains its own font where the font of text is declined";
    outcome =
      (appearance_root_work appearance_dependencies_stated {
        fonts.text = null;
      } { }).programs;
    expectation = [
      "/sddm"
      "/catppuccin-sddm-macchiato-blue"
      "/bibata-cursors"
    ];
  }
  {
    name = "an exception of the greeter overrides the cursor and the size of the font";
    outcome =
      let
        theme_section = appearance_theme appearance_dependencies_stated {
          cursor.name = "Bibata-Modern-Ice";
          fonts.text.size = 10;
        } { };
      in
      {
        inherit (theme_section) CursorTheme Font;
      };
    expectation = {
      CursorTheme = "Bibata-Modern-Ice";
      Font = "Iosevka Nerd Font,10";
    };
  }
  {
    name = "an exception that declines every concern retains the greeter of SDDM as it is";
    outcome = appearance_theme appearance_dependencies_stated {
      theme = null;
      cursor = null;
      fonts.text = null;
    } { };
    expectation = {
      Current = "";
      FacesDir = "/usr/share/sddm/faces";
      ThemeDir = "/usr/share/sddm/themes";
    };
  }
  {
    name = "a stated theme wins over the theme of the flavor";
    outcome =
      let
        stated_value.theme = {
          name = "breeze";
          packages = [ "/breeze" ];
        };
      in
      {
        current =
          (appearance_theme appearance_dependencies_stated { } stated_value).Current;
        inherit (appearance_root_work appearance_dependencies_stated { } stated_value)
          programs
          ;
      };
    expectation = {
      current = "breeze";
      programs = [
        "/sddm"
        "/breeze"
        "/bibata-cursors"
      ];
    };
  }
  {
    name = "an exception of the cursor without a cursor of the flavor is an error";
    outcome =
      map (concern_error: concern_error.variant)
        (appearance_yielded appearance_dependencies {
          cursor.name = "Bibata-Modern-Ice";
        } { }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "users whose cursors differ leave SDDM with its own cursor";
    outcome =
      (appearance_theme appearance_dependencies_differing { } { }) ? CursorTheme;
    expectation = false;
  }
]
