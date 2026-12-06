{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    coreutils
    formats
    kdePackages
    lib
    weston
    xorg
    ;
  inherit (lib) boolToString optionalAttrs;
  inherit (cymenixos)
    adapter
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
  keyboard_settings = structure "greeter keyboard" {
    layout = field type.text { default = "us"; };
    model = field type.text { default = "pc104"; };
    variant = field type.text { default = ""; };
    options = field type.text { default = "terminate:ctrl_alt_bksp"; };
  };
  greeter_settings = structure "sddm greeter" {
    packages = list_field type.derivation;
  };
  theme_settings = structure "sddm theme" {
    name = field type.text { default = ""; };
    packages = list_field type.derivation;
    cursor = field type.text { default = ""; };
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
  };
  settings = structure "sddm" {
    package = field type.derivation { default = kdePackages.sddm; };
    greeter = field greeter_settings { default = { }; };
    theme = field theme_settings { default = { }; };
    server = field display_servers { default = "wayland"; };
    pixel_density = field pixel_densities { default = "normal_density"; };
    keyboard = field keyboard_settings { default = { }; };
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
      inherit (settings) package theme keyboard;
      sddm = package.override { extraPackages = settings.greeter.packages; };
      high_density = boolToString (settings.pixel_density == "high_density");
      compositor_configuration = ini.generate "weston.ini" {
        keyboard = {
          keymap_layout = keyboard.layout;
          keymap_model = keyboard.model;
          keymap_options = keyboard.options;
          keymap_variant = keyboard.variant;
        };
        libinput = {
          enable-tap = "true";
          left-handed = "false";
        };
      };
      compositor_command = concatStringsSep " " [
        "${weston}/bin/weston"
        "--shell=kiosk"
        "--config=${compositor_configuration}"
      ];
      general_sections = {
        General = {
          DefaultSession = "";
          DisplayServer = settings.server;
          HaltCommand = actions.shutdown;
          RebootCommand = actions.restart;
          Numlock = "none";
        };
        Theme = {
          Current = theme.name;
          CursorTheme = theme.cursor;
          FacesDir = "/usr/share/sddm/faces";
          ThemeDir = "/usr/share/sddm/themes";
        };
        Users = {
          HideShells = refusal;
          MaximumUid = 30000;
        };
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
      repetition_presence = automatic_login.repetition == "repeated_login";
      repeated_login = boolToString repetition_presence;
      login_section = optionalAttrs login_presence {
        Autologin = {
          User = automatic_login.account;
          Session = automatic_login.session.desktop_entry;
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
      outcome = {
        contributions = [
          (contribution ports.flavors.startup.init { services = [ service ]; })
          (contribution ports.flavors.services.message_bus {
            providers = [ package.unwrapped ];
          })
          (contribution ports.flavors.security.authentication.stack {
            services = authentication_services;
          })
          (contribution ports.flavors.base.hierarchy {
            programs = [ sddm ] ++ theme.packages;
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
