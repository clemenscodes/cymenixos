{ cymenixos, platform }:
let
  inherit (cymenixos) type;
  inherit (builtins) match readFile;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "monitoring.resources";
  port_node = cymenixos.tree.nodes."flavors/applications/monitoring/resources";
  adapter = port_node.adapters.btop;
  resources.adapter = "btop";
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
  file_value =
    path: pattern: contributions:
    match ".*${pattern}.*" (readFile (fixture.file_source path contributions));
  background =
    contributions:
    file_value ".config/btop/themes/palette.theme" "theme[[]main_bg[]]=\"([^\"]*)\""
      contributions;
  color_theme =
    assembly:
    file_value ".config/btop/btop.conf" "color_theme = \"([^\"]*)\""
      assembly.contributions;
  exception_background =
    user:
    background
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
      plain_instance = color_theme plain_instance;
      themed_instance = color_theme themed_instance;
    };
    expectation = {
      plain_instance = [ "Default" ];
      themed_instance = [ "palette.theme" ];
    };
  }
  {
    name = "the exception of the appearance alice states reaches the btop of alice alone";
    outcome = {
      alice = exception_background "alice";
      bob = exception_background "bob";
    };
    expectation = {
      alice = [ "#102030" ];
      bob = [ "#24273a" ];
    };
  }
  {
    name = "the package of btop is a derivation, never a text";
    outcome = settings_errors { package = "btop"; };
    expectation = [ "type_mismatch" ];
  }
]
