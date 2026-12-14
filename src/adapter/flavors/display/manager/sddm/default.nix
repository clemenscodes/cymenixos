{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    listToAttrs
    ;
  inherit (cymenixos.linux.structures) channels;
  inherit (packages)
    catppuccin-sddm
    coreutils
    formats
    kdePackages
    lib
    weston
    xorg
    ;
  inherit (lib)
    boolToString
    filterAttrs
    mapNullable
    optional
    optionalAttrs
    ;
  inherit (cymenixos)
    adapter
    concern
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field list_field;
  ini = formats.ini { };
  inherit (xorg) xorgserver;
  identifier_field = field (type.option type.integer) { default = null; };
  identifiers = structure "sddm account identifiers" {
    minimum = identifier_field;
    maximum = identifier_field;
  };
  account_settings = structure "sddm accounts" {
    identifiers = field identifiers { default = { }; };
  };
  value_presence = _: value: value != null;
  stated_values = filterAttrs value_presence;
  acceleration_profiles = {
    adaptive_profile = "adaptive";
    flat_profile = "flat";
  };
  keyboard_section =
    keyboard:
    let
      inherit (keyboard) repetition;
      options = if keyboard.options == [ ] then null else keyboard.options;
    in
    stated_values {
      keymap_model = keyboard.model;
      keymap_layout = keyboard.layout;
      keymap_variant = keyboard.variant;
      keymap_options = mapNullable (concatStringsSep ",") options;
      repeat-delay = mapNullable (value: value.delay) repetition;
      repeat-rate = mapNullable (value: value.rate) repetition;
    };
  pointer_section =
    pointer:
    let
      left_hand = handedness: boolToString (handedness == "left_hand");
      profile = acceleration: acceleration_profiles.${acceleration};
    in
    stated_values {
      enable-tap = mapNullable boolToString pointer.tapping;
      left-handed = mapNullable left_hand pointer.handedness;
      disable-while-typing = mapNullable boolToString pointer.typing.suppression;
      middle-button-emulation = mapNullable boolToString pointer.middle_button.emulation;
      accel-profile = mapNullable profile pointer.acceleration;
      natural-scroll = mapNullable boolToString pointer.natural_scrolling;
    };
  greeter_settings = structure "sddm greeter" {
    packages = list_field type.derivation;
  };
  catppuccin_greeters = {
    "Catppuccin Latte" = {
      directory_prefix = "catppuccin-latte";
      package_flavor = "latte";
      accents = {
        rosewater = "#dc8a78";
        flamingo = "#dd7878";
        pink = "#ea76cb";
        mauve = "#8839ef";
        red = "#d20f39";
        maroon = "#e64553";
        peach = "#fe640b";
        yellow = "#df8e1d";
        green = "#40a02b";
        teal = "#179299";
        sky = "#04a5e5";
        sapphire = "#209fb5";
        blue = "#1e66f5";
        lavender = "#7287fd";
      };
    };
    "Catppuccin Frappe" = {
      directory_prefix = "catppuccin-frappe";
      package_flavor = "frappe";
      accents = {
        rosewater = "#f2d5cf";
        flamingo = "#eebebe";
        pink = "#f4b8e4";
        mauve = "#ca9ee6";
        red = "#e78284";
        maroon = "#ea999c";
        peach = "#ef9f76";
        yellow = "#e5c890";
        green = "#a6d189";
        teal = "#81c8be";
        sky = "#99d1db";
        sapphire = "#85c1dc";
        blue = "#8caaee";
        lavender = "#babbf1";
      };
    };
    "Catppuccin Macchiato" = {
      directory_prefix = "catppuccin-macchiato";
      package_flavor = "macchiato";
      accents = {
        rosewater = "#f4dbd6";
        flamingo = "#f0c6c6";
        pink = "#f5bde6";
        mauve = "#c6a0f6";
        red = "#ed8796";
        maroon = "#ee99a0";
        peach = "#f5a97f";
        yellow = "#eed49f";
        green = "#a6da95";
        teal = "#8bd5ca";
        sky = "#91d7e3";
        sapphire = "#7dc4e4";
        blue = "#8aadf4";
        lavender = "#b7bdf8";
      };
    };
    "Catppuccin Mocha" = {
      directory_prefix = "catppuccin-mocha";
      package_flavor = "mocha";
      accents = {
        rosewater = "#f5e0dc";
        flamingo = "#f2cdcd";
        pink = "#f5c2e7";
        mauve = "#cba6f7";
        red = "#f38ba8";
        maroon = "#eba0ac";
        peach = "#fab387";
        yellow = "#f9e2af";
        green = "#a6e3a1";
        teal = "#94e2d5";
        sky = "#89dceb";
        sapphire = "#74c7ec";
        blue = "#89b4fa";
        lavender = "#b4befe";
      };
    };
  };
  greeter = structure "sddm greeter theme" {
    package = field type.derivation { default = catppuccin-sddm; };
    directory_prefix = field type.text { };
    package_flavor = field type.text { };
    accents = field (type.map type.text) { };
  };
  theme_settings = structure "sddm theme" {
    name = field (type.option type.text) { default = null; };
    packages = list_field type.derivation;
    greeters = field (type.map greeter) { default = catppuccin_greeters; };
  };
  font_text = font: "${font.family},${toString font.size}";
  greeter_theme =
    stated_greeter: theme: font:
    let
      inherit (cymenixos.appearance) nearest_color;
      accent = nearest_color stated_greeter.accents theme.palette.accent;
      font_overrides = optionalAttrs (font != null) {
        font = font.family;
        fontSize = toString font.size;
      };
    in
    {
      name = "${stated_greeter.directory_prefix}-${accent}";
      package = stated_greeter.package.override (
        {
          flavor = stated_greeter.package_flavor;
          inherit accent;
        }
        // font_overrides
      );
    };
  display_servers = type.enumeration [
    "wayland"
    "x11"
  ];
  authentication_services = [
    {
      name = "sddm";
      purpose = "display_login";
      login_record = true;
    }
    {
      name = "sddm-greeter";
      purpose = "display_login";
      admission = {
        rule = "passage";
        accounts = [ "sddm" ];
      };
    }
    {
      name = "sddm-autologin";
      purpose = "display_login";
      admission.rule = "passage";
      login_record = true;
    }
  ];
  state_arguments = [
    "--directory"
    "--owner=sddm"
    "--group=sddm"
    "--mode=0750"
    "/var/lib/sddm"
  ];
  state_invocation = process.invocation "${coreutils}/bin/install" state_arguments;
  action_error = error.mismatch.type {
    path = [ "adapter" ];
    expectation = "a login that states the actions of a session";
    finding = "a login without actions";
  };
  session_error =
    session:
    error.mismatch.type {
      path = [
        "automatic_login"
        "session"
      ];
      expectation = "a session of flavors.(flavor).display.sessions";
      finding = session;
    };
  entry_error =
    session:
    error.mismatch.type {
      path = [
        "automatic_login"
        "session"
      ];
      expectation = "a session with a desktop entry";
      finding = "${session} without one";
    };
  greeter_probe = cymenixos.tree.families."flavors/display/manager/greeter_probe";
in
adapter {
  port = ports.flavors.display.manager;
  name = "sddm";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "bus"
    "authentication"
    "root"
    "probes"
  ];
  required_realizations = [
    "bus"
    "authentication"
    "root"
  ];
  dependencies = {
    realizations = {
      applications = type.realizations "applications" channels.applications;
      userland = type.realizations "userland" channels.userland;
      locale = type.realizations "locale" channels.locale;
    };
    login = type.adapter ports.flavors.session.login;
    userland = type.adapter ports.flavors.base.userland;
    keyboard = type.map (type.adapter ports.flavors.input.keyboard);
    pointer = type.map (type.adapter ports.flavors.input.pointer);
    theme = type.map (type.adapter ports.flavors.appearance.theme);
    cursor = type.map (type.adapter ports.flavors.appearance.cursor);
    fonts.text = type.map (type.adapter ports.flavors.appearance.fonts.text);
  };
  settings = structure "sddm" {
    package = field type.derivation { default = kdePackages.sddm; };
    greeter = field greeter_settings { default = { }; };
    theme = field theme_settings { default = { }; };
    server = field display_servers { default = "wayland"; };
    high_density = field type.boolean { default = false; };
    accounts = field account_settings { default = { }; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    input = field cymenixos.input.structures.exception { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies.login) actions;
      inherit ((builtins.head dependencies.realizations.userland).value.shell)
        refusal
        ;
      inherit (dependencies) sessions;
      inherit (settings) package;
      exceptions = settings.appearance;
      inherit (cymenixos.appearance) shared_interface;
      keyboard_concern = concern {
        port = ports.flavors.input.keyboard;
        interface = shared_interface dependencies.keyboard;
        exception = settings.input.keyboard;
        path = [
          "input"
          "keyboard"
        ];
      };
      pointer_concern = concern {
        port = ports.flavors.input.pointer;
        interface = shared_interface dependencies.pointer;
        exception = settings.input.pointer;
        path = [
          "input"
          "pointer"
        ];
      };
      keyboard = keyboard_concern.value;
      pointer = pointer_concern.value;
      theme_concern = concern {
        port = ports.flavors.appearance.theme;
        interface = shared_interface dependencies.theme;
        exception = exceptions.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      cursor_concern = concern {
        port = ports.flavors.appearance.cursor;
        interface = shared_interface dependencies.cursor;
        exception = exceptions.cursor;
        path = [
          "appearance"
          "cursor"
        ];
      };
      font_concern = concern {
        port = ports.flavors.appearance.fonts.text;
        interface = shared_interface dependencies.fonts.text;
        exception = exceptions.fonts.text;
        path = [
          "appearance"
          "fonts"
          "text"
        ];
      };
      theme = theme_concern.value;
      cursor = cursor_concern.value;
      font = font_concern.value;
      stated_greeter =
        if settings.theme.name == null && theme != null then
          settings.theme.greeters.${theme.name} or null
        else
          null;
      greeter_presence = stated_greeter != null;
      chosen_greeter = greeter_theme stated_greeter theme font;
      theme_name =
        if greeter_presence then chosen_greeter.name else settings.theme.name;
      theme_packages =
        settings.theme.packages ++ optional greeter_presence chosen_greeter.package;
      cursor_packages = optional (cursor != null) cursor.package;
      cursor_entries = optionalAttrs (cursor != null) {
        CursorTheme = cursor.name;
        CursorSize = cursor.size;
      };
      font_entries = optionalAttrs (font != null) { Font = font_text font; };
      inherit (settings.accounts) identifiers;
      sddm = package.override { extraPackages = settings.greeter.packages; };
      high_density = boolToString settings.high_density;
      section_presence = _: section: section != { };
      compositor_sections = filterAttrs section_presence {
        keyboard = if keyboard == null then { } else keyboard_section keyboard;
        libinput = if pointer == null then { } else pointer_section pointer;
      };
      compositor_configuration = ini.generate "weston.ini" compositor_sections;
      compositor_command = concatStringsSep " " [
        "${weston}/bin/weston"
        "--shell=kiosk"
        "--config=${compositor_configuration}"
      ];
      identifier_entries = stated_values {
        MinimumUid = identifiers.minimum;
        MaximumUid = identifiers.maximum;
      };
      inherit (node) memory;
      memory_entries = stated_values {
        RememberLastUser = mapNullable boolToString memory.account;
        RememberLastSession = mapNullable boolToString memory.session;
      };
      general_sections = {
        General = {
          DefaultSession = "";
          DisplayServer = settings.server;
          HaltCommand = actions.shutdown;
          RebootCommand = actions.restart;
          Numlock = "none";
        };
        Theme = {
          Current = if theme_name == null then "" else theme_name;
          FacesDir = "/usr/share/sddm/faces";
          ThemeDir = "/usr/share/sddm/themes";
        }
        // cursor_entries
        // font_entries;
        Users = {
          HideShells = refusal;
        }
        // identifier_entries
        // memory_entries;
      };
      wayland_section.Wayland = {
        CompositorCommand = compositor_command;
        EnableHiDPI = high_density;
        SessionDir = "/usr/share/wayland-sessions";
      };
      x11_section.X11 = {
        EnableHiDPI = high_density;
        ServerPath = "${xorgserver}/bin/X";
        SessionDir = "/usr/share/xsessions";
      };
      server_sections = {
        wayland = wayland_section;
        x11 = x11_section;
      };
      server_section = server_sections.${settings.server};
      inherit (node) automatic_login;
      login_presence = automatic_login != null;
      session_presence = login_presence && sessions ? ${automatic_login.session};
      session_start = sessions.${automatic_login.session}.start;
      session_naming_presence =
        naming: naming.command == session_start.command && naming.desktop_entry != null;
      session_namings = filter session_naming_presence (
        cymenixos.linux.offer_values dependencies.realizations.applications
      );
      session_entry_presence = session_presence && session_namings != [ ];
      session_errors =
        optional (login_presence && !session_presence) (
          session_error automatic_login.session
        )
        ++ optional (session_presence && !session_entry_presence) (
          entry_error automatic_login.session
        );
      repeated_login = boolToString automatic_login.repetition;
      login_section = optionalAttrs session_entry_presence {
        Autologin = {
          User = automatic_login.account;
          Session = (head session_namings).desktop_entry;
          Relogin = repeated_login;
        };
      };
      configuration = ini.generate "sddm.conf" (
        general_sections // server_section // login_section
      );
      locale_variables = cymenixos.linux.field_values [ "session_variables" ] (
        cymenixos.linux.offer_values dependencies.realizations.locale
      );
      locale_environment = listToAttrs (
        map (variable: {
          inherit (variable) name value;
        }) locale_variables
      );
      service = {
        name = "sddm";
        log.name = "sddm";
        dependencies = [ ports.flavors.session.login ];
        invocation = process.invocation "${sddm}/bin/sddm" [ ] // {
          environment = locale_environment;
        };
      };
      errors =
        session_errors
        ++ theme_concern.errors
        ++ cursor_concern.errors
        ++ font_concern.errors
        ++ keyboard_concern.errors
        ++ pointer_concern.errors;
      outcome = {
        inherit errors;
        interface.realization = {
          probes = [ { probes = [ (greeter_probe.probe sessions) ]; } ];
          services = [ { services = [ service ]; } ];
          bus = [ { providers = [ package.unwrapped ]; } ];
          authentication = [ { services = authentication_services; } ];
          root = [
            {
              programs = [ sddm ] ++ theme_packages ++ cursor_packages;
              service_accounts = [
                {
                  name = "sddm";
                  home = "/var/lib/sddm";
                }
              ];
              configuration_files = [
                {
                  path = "/etc/sddm.conf";
                  source = "${configuration}";
                }
              ];
              phases.transition = [ state_invocation ];
            }
          ];
        };
      };
    in
    if actions == null then { errors = [ action_error ]; } else outcome;
}
