{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    elemAt
    head
    length
    match
    ;
  inherit (fixture)
    instance
    entry_paths
    program_names
    session_variables
    ;
  browser_node = cymenixos.tree.nodes."flavors/applications/browsers";
  adapter = browser_node.adapters.brave;
  variants = errors: map (stated_error: stated_error.variant) errors;
  default_settings = filling {
    type = adapter.settings;
    value = { };
  };
  browser =
    settings:
    instance {
      applications.browsers = {
        adapter = [ "brave" ];
        default_browser = "brave";
        adapters.brave = settings;
      };
      key = "browsers.adapters.brave";
    };
  brave = {
    extensions = [ "extension" ];
    dictionaries = [ ];
  };
  home_paths =
    settings: name: entry_paths name (browser settings).realization.home;
  persistent_paths =
    settings:
    cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] (browser settings).realization.home;
  browser_command_line =
    browser_program:
    let
      flag_pattern = ".*--add-flags ('([^']*)'|([^ '\n]+))[^\n]*\n.*";
      flags = match flag_pattern browser_program.preFixup;
      quoted_flags = elemAt flags 1;
      single_flag = elemAt flags 2;
    in
    if flags == null then
      ""
    else if quoted_flags != null then
      quoted_flags
    else
      single_flag;
  direct_program =
    settings: desktop:
    let
      outcome = adapter.implementation {
        node = filling {
          type = adapter.port.settings;
          value = { };
        };
        settings = filling {
          type = adapter.settings;
          value = brave // settings;
        };
        entries.adapter = "brave";
        dependencies = {
          theme = null;
          region = null;
          inherit desktop;
        };
      };
    in
    head (
      cymenixos.linux.field_values [ "programs" ] outcome.interface.realization.home
    );
  wayland_desktop.display_protocol = "wayland";
  wayland_arguments = "--ozone-platform=wayland --enable-wayland-ime";
  arguments_path = user: [
    "preferences"
    user
    "flavors"
    "console"
    "applications"
    "browsers"
    "adapters"
    "brave"
    "command_line"
    "arguments"
  ];
  argument_errors =
    argument:
    (browser (brave // { command_line.arguments = [ argument ]; })).errors;
  error_path = stated_error: stated_error.path;
in
[
  {
    name = "a machine whose flavor names brave assembles without errors";
    outcome = map cymenixos.error.description (browser brave).errors;
    expectation = [ ];
  }
  {
    name = "brave states no package of its own and installs no extension by default";
    outcome = {
      inherit (default_settings) package dictionaries;
      extensions = length default_settings.extensions;
    };
    expectation = {
      package = null;
      dictionaries = null;
      extensions = 0;
    };
  }
  {
    name = "brave installs the browser brave for its user";
    outcome = program_names (browser brave).realization.home;
    expectation = [ "brave" ];
  }
  {
    name = "the default browser brave states brave in BROWSER";
    outcome = session_variables (browser brave).realization.home;
    expectation = [
      {
        name = "BROWSER";
        value = "brave";
        separator = null;
      }
    ];
  }
  {
    name = "brave turns on its own features by default, beside those of the display";
    outcome = browser_command_line (direct_program { } wayland_desktop);
    expectation =
      wayland_arguments
      + " --enable-features=AcceleratedVideoDecodeLinuxGL"
      + ",AcceleratedVideoEncoder,WaylandWindowDecorations"
      + " --disable-features=OutdatedBuildDetector"
      + ",UseChromeOSDirectVideoDecoder";
  }
  {
    name = "declared features of brave replace its own, and the display retains its features";
    outcome = browser_command_line (
      direct_program {
        command_line.features.deactivations = [ ];
      } wayland_desktop
    );
    expectation =
      wayland_arguments
      + " --enable-features=AcceleratedVideoDecodeLinuxGL"
      + ",AcceleratedVideoEncoder,WaylandWindowDecorations";
  }
  {
    name = "an argument with features is an error of brave at its own path";
    outcome = map error_path (argument_errors "--enable-features=Translate");
    expectation = [
      (arguments_path "alice")
      (arguments_path "bob")
    ];
  }
  {
    name = "a package of brave is a derivation, never a text";
    outcome = variants (
      type.errors {
        type = adapter.settings;
        value.package = "brave";
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "brave retains its files below the directory of Brave";
    outcome = home_paths brave "files";
    expectation = [
      ".config/BraveSoftware/Brave-Browser/External Extensions/extension.json"
    ];
  }
  {
    name = "brave retains its configuration and its cache";
    outcome = persistent_paths brave;
    expectation = [
      ".cache/BraveSoftware"
      ".config/BraveSoftware"
    ];
  }
  {
    name = "brave names its command, its desktop entry and its default";
    outcome = {
      inherit ((browser brave).interface) default_selection;
      inherit ((browser brave).interface.application) command;
      inherit (head (browser brave).realization.applications)
        desktop_entry
        window_class
        ;
    };
    expectation = {
      default_selection = true;
      command = "brave";
      desktop_entry = "brave-browser.desktop";
      window_class = "brave-browser";
    };
  }
]
