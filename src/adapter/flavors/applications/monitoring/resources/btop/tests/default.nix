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
  configuration_file =
    theme_name:
    writeText "btop.conf" (
      replaceStrings [ "@color_theme@" ] [ theme_name ] configuration_template
    );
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
    (theme_adapter.implementation { settings = theme_settings; }).interface.palette;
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
]
