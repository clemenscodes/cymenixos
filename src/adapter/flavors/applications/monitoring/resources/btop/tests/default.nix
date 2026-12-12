{ cymenixos, platform }:
let
  inherit (cymenixos) filling type;
  inherit (builtins) readFile replaceStrings;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    ;
  key = "monitoring.resources.adapters.btop";
  port_node = cymenixos.tree.nodes."flavors/applications/monitoring/resources";
  adapter = port_node.adapters.btop;
  resources.adapter = [ "btop" ];
  plain_instance = instance {
    applications.monitoring = { inherit resources; };
    inherit key;
  };
  themed_instance = instance {
    applications.monitoring = { inherit resources; };
    flavor.appearance.theme.adapter = "catppuccin";
    inherit key;
  };
  alice_exception.applications.monitoring.resources.appearance = {
    theme.palette.background = "#102030";
  };
  configuration_template = readFile ../foreign_code/btop.conf;
  theme_template = readFile ../foreign_code/palette.theme;
  configuration_file = keyed_configuration_file "";
  keyed_configuration_file =
    keys: theme_name:
    writeText "btop.conf" (
      replaceStrings [ "@color_theme@" "@keys@" ] [ theme_name keys ]
        configuration_template
    );
  keyboard_instance =
    {
      style ? "vim_style",
      input ? { },
    }:
    instance {
      applications.monitoring.resources = resources // {
        inherit input;
      };
      flavor.input.keyboard = {
        adapter = "xkb";
        layout = "de";
        bindings = { inherit style; };
      };
      inherit key;
    };
  vim_input.keyboard.bindings.style = "vim_style";
  vim_instance = keyboard_instance {
    style = null;
    input = vim_input;
  };
  keyboardless_instance = instance {
    applications.monitoring.resources = resources // {
      input = vim_input;
    };
    inherit key;
  };
  error_variant = stated_error: stated_error.variant;
  theme_file =
    palette:
    writeText "palette.theme" (
      cymenixos.appearance.palette_text palette theme_template
    );
  theme_source = file_source ".config/btop/themes/palette.theme";
  configuration_source =
    assembly: file_source ".config/btop/btop.conf" assembly.contributions;
  theme_adapter =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  theme_settings = filling {
    type = theme_adapter.settings;
    value = { };
  };
  flavor_palette =
    (theme_adapter.implementation {
      node.shape.corner_radius = null;
      settings = theme_settings;
    }).interface.palette;
  exception_palette = flavor_palette // {
    background = "#102030";
  };
  exception_theme_source =
    user:
    theme_source
      (instance {
        applications.monitoring = { inherit resources; };
        flavor.appearance.theme.adapter = "catppuccin";
        alice = alice_exception;
        inherit key user;
      }).contributions;
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with btop assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "btop is a program of the person";
    outcome = program_names plain_instance.contributions;
    expectation = [ "btop" ];
  }
  {
    name = "btop places its configuration in the home";
    outcome = entry_paths "files" plain_instance.contributions;
    expectation = [ ".config/btop/btop.conf" ];
  }
  {
    name = "btop places the file of the theme beside its configuration";
    outcome = entry_paths "files" themed_instance.contributions;
    expectation = [
      ".config/btop/btop.conf"
      ".config/btop/themes/palette.theme"
    ];
  }
  {
    name = "btop shows its theme Default without a theme and the palette with one";
    outcome = {
      plain_instance = configuration_source plain_instance;
      themed_instance = configuration_source themed_instance;
    };
    expectation = {
      plain_instance = "${configuration_file "Default"}";
      themed_instance = "${configuration_file "palette.theme"}";
    };
  }
  {
    name = "the exception of the appearance alice states reaches the btop of alice alone";
    outcome = {
      alice = exception_theme_source "alice";
      bob = exception_theme_source "bob";
    };
    expectation = {
      alice = "${theme_file exception_palette}";
      bob = "${theme_file flavor_palette}";
    };
  }
  {
    name = "the package of btop is a derivation, never a text";
    outcome = settings_errors { package = "btop"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "btop moves with the keys of vim only where the person states it";
    outcome = {
      plain = configuration_source plain_instance;
      vim = configuration_source vim_instance;
    };
    expectation = {
      plain = "${configuration_file "Default"}";
      vim = "${keyed_configuration_file "vim_keys = True\n" "Default"}";
    };
  }
  {
    name = "btop moves with the keys of vim where the keyboard states their style";
    outcome = configuration_source (keyboard_instance { });
    expectation = "${keyed_configuration_file "vim_keys = True\n" "Default"}";
  }
  {
    name = "a stated style of the keys of btop wins over the style of the keyboard";
    outcome = configuration_source (keyboard_instance {
      input.keyboard.bindings.style = "standard_style";
    });
    expectation = "${keyed_configuration_file "vim_keys = False\n" "Default"}";
  }
  {
    name = "btop keeps its own keys where the node declines the keyboard";
    outcome = configuration_source (keyboard_instance {
      input.keyboard.presence = "absence";
    });
    expectation = "${configuration_file "Default"}";
  }
  {
    name = "a style of the keys of btop without a keyboard of the flavor is an error for each user";
    outcome = map error_variant keyboardless_instance.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name = "btop offers its desktop entry and is the default monitor only where the node names it";
    outcome = {
      inherit (plain_instance.interface.application) desktop_entry;
      inherit (plain_instance.interface) default;
    };
    expectation = {
      desktop_entry = "btop.desktop";
      default = false;
    };
  }
]
