{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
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
    contribution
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
  pixel_densities = type.enumeration [
    "normal_density"
    "high_density"
  ];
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
  presence_text = presence: boolToString (presence == "presence");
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
      natural_scrolling = scrolling: boolToString (scrolling == "natural_scrolling");
      profile = acceleration: acceleration_profiles.${acceleration};
    in
    stated_values {
      enable-tap = mapNullable presence_text pointer.tapping;
      left-handed = mapNullable left_hand pointer.handedness;
      disable-while-typing = mapNullable presence_text pointer.typing.suppression;
      middle-button-emulation = mapNullable presence_text pointer.middle_button.emulation;
      accel-profile = mapNullable profile pointer.acceleration;
      natural-scroll = mapNullable natural_scrolling pointer.scrolling;
    };
  greeter_settings = structure "sddm greeter" {
    packages = list_field type.derivation;
  };
  family_settings = structure "sddm theme families" {
    catppuccin = field type.derivation { default = catppuccin-sddm; };
  };
  theme_settings = structure "sddm theme" {
    name = field (type.option type.text) { default = null; };
    packages = list_field type.derivation;
    families = field family_settings { default = { }; };
  };
  font_text = font: "${font.family},${toString font.size}";
  catppuccin_theme =
    families: identity: font:
    let
      font_overrides = optionalAttrs (font != null) {
        font = font.family;
        fontSize = toString font.size;
      };
    in
    {
      name = "catppuccin-${identity.variant}-${identity.accent}";
      package = families.catppuccin.override (
        {
          flavor = identity.variant;
          inherit (identity) accent;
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
      login_record = "retention";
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
      login_record = "retention";
    }
  ];
  state_arguments = [
    "--directory"
    "--owner=sddm"
    "--group=sddm"
    "--mode=0750"
    "/var/lib/sddm"
  ];
  state_step =
    process.program_step "sddm_state" "${coreutils}/bin/install" state_arguments
      [ "activation" ];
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
in
adapter {
  port = ports.flavors.display.manager;
  name = "sddm";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  dependencies = {
    login = type.adapter ports.flavors.session.login;
    userland = type.adapter ports.flavors.base.userland;
    locale = type.option (type.adapter ports.flavors.identity.locale);
    keyboard = type.map (type.adapter ports.flavors.input.keyboard);
    pointer = type.map (type.adapter ports.flavors.input.pointer);
  };
  settings = structure "sddm" {
    package = field type.derivation { default = kdePackages.sddm; };
    greeter = field greeter_settings { default = { }; };
    theme = field theme_settings { default = { }; };
    server = field display_servers { default = "wayland"; };
    pixel_density = field pixel_densities { default = "normal_density"; };
    accounts = field account_settings { default = { }; };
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
      inherit (dependencies.userland.shell) refusal;
      inherit (dependencies) sessions;
      inherit (settings) package;
      exceptions = node.appearance;
      inherit (cymenixos.appearance) shared_interface;
      keyboard_concern = concern {
        port = ports.flavors.input.keyboard;
        interface = shared_interface dependencies.keyboard;
        exception = node.input.keyboard;
        path = [
          "input"
          "keyboard"
        ];
      };
      pointer_concern = concern {
        port = ports.flavors.input.pointer;
        interface = shared_interface dependencies.pointer;
        exception = node.input.pointer;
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
      family_theme_presence =
        settings.theme.name == null
        && theme != null
        && theme.identity.family == "catppuccin";
      family_theme = catppuccin_theme settings.theme.families theme.identity font;
      theme_name =
        if family_theme_presence then family_theme.name else settings.theme.name;
      theme_packages =
        settings.theme.packages ++ optional family_theme_presence family_theme.package;
      cursor_packages = optional (cursor != null) cursor.package;
      cursor_entries = optionalAttrs (cursor != null) {
        CursorTheme = cursor.name;
        CursorSize = cursor.size;
      };
      font_entries = optionalAttrs (font != null) { Font = font_text font; };
      inherit (settings.accounts) identifiers;
      sddm = package.override { extraPackages = settings.greeter.packages; };
      high_density = boolToString (settings.pixel_density == "high_density");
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
        RememberLastUser = mapNullable presence_text memory.account;
        RememberLastSession = mapNullable presence_text memory.session;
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
      session_errors = optional (login_presence && !session_presence) (
        session_error automatic_login.session
      );
      session_start = sessions.${automatic_login.session}.start;
      repetition_presence = automatic_login.repetition == "repeated_login";
      repeated_login = boolToString repetition_presence;
      login_section = optionalAttrs session_presence {
        Autologin = {
          User = automatic_login.account;
          Session = session_start.desktop_entry;
          Relogin = repeated_login;
        };
      };
      configuration = ini.generate "sddm.conf" (
        general_sections // server_section // login_section
      );
      inherit (dependencies) locale;
      locale_environment =
        if locale == null then
          { }
        else
          {
            LANG = locale.language_tag;
            LOCALE_ARCHIVE = locale.archive;
          };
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
        contributions = [
          (contribution ports.flavors.startup.init { services = [ service ]; })
          (contribution ports.flavors.services.message_bus {
            providers = [ package.unwrapped ];
          })
          (contribution ports.flavors.security.authentication.stack {
            services = authentication_services;
          })
          (contribution ports.flavors.base.hierarchy {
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
            steps.transition = [ state_step ];
          })
        ];
      };
    in
    if actions == null then { errors = [ action_error ]; } else outcome;
}
