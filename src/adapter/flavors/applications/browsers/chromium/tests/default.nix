{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos)
    filling
    packages
    type
    ;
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
  adapter = browser_node.adapters.chromium;
  variants = errors: map (stated_error: stated_error.variant) errors;
  default_settings = filling {
    type = adapter.settings;
    value = { };
  };
  settings_errors =
    value:
    variants (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  browser =
    settings:
    instance {
      applications.browsers = {
        default_browser = "chromium";
        adapter = [ "chromium" ];
        adapters.chromium = settings;
      };
      key = "browsers.adapters.chromium";
    };
  themed_browser =
    exception:
    instance {
      applications.browsers = {
        adapter = [ "chromium" ];
        adapters.chromium = no_extensions;
        appearance = exception;
      };
      flavor.appearance.theme.adapter = "catppuccin";
      key = "browsers.adapters.chromium";
    };
  regional_browser = instance {
    applications.browsers.adapter = [ "chromium" ];
    flavor.region = {
      adapter = "glibc";
      language = "de_DE.UTF-8";
    };
    key = "browsers.adapters.chromium";
  };
  dictionary_directory = ".config/chromium/Dictionaries";
  extension_directory = ".config/chromium/External Extensions";
  extension_path = extension: "${extension_directory}/${extension}.json";
  home_paths =
    settings: name:
    let
      homes = (browser settings).realization.home;
    in
    entry_paths name homes;
  persistent_paths =
    settings:
    cymenixos.linux.field_values [
      "persistence"
      "directories"
    ] (browser settings).realization.home;
  program =
    settings:
    head (
      cymenixos.linux.field_values [ "programs" ] (browser settings).realization.home
    );
  browser_command_line =
    browser_program:
    let
      text = browser_program.buildCommand or browser_program.preFixup;
      flag_pattern = ".*--add-flags ('([^']*)'|([^ '\n]+))[^\n]*\n.*";
      flags = match flag_pattern text;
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
          value = no_extensions // settings;
        };
        entries.adapter = "chromium";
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
  command_line =
    settings: desktop: browser_command_line (direct_program settings desktop);
  wayland_desktop.display_protocol = "wayland";
  wayland_arguments = "--ozone-platform=wayland --enable-wayland-ime";
  themed_command_line =
    exception:
    browser_command_line (
      head (
        cymenixos.linux.field_values [
          "programs"
        ] (themed_browser exception).realization.home
      )
    );
  no_extensions = {
    extensions = [ ];
  };
  arguments_path = user: [
    "preferences"
    user
    "flavors"
    "console"
    "applications"
    "browsers"
    "adapters"
    "chromium"
    "command_line"
    "arguments"
  ];
  argument_errors =
    argument: (browser { command_line.arguments = [ argument ]; }).errors;
  error_path = stated_error: stated_error.path;
in
[
  {
    name = "a machine whose flavor names chromium assembles without errors";
    outcome = map cymenixos.error.description (browser { }).errors;
    expectation = [ ];
  }
  {
    name = "chromium states no package of its own by default";
    outcome = default_settings.package;
    expectation = null;
  }
  {
    name = "chromium states no argument and no feature of its own by default";
    outcome = default_settings.command_line;
    expectation = {
      arguments = [ ];
      features = {
        activations = [ ];
        deactivations = [ ];
      };
    };
  }
  {
    name = "chromium on a desktop of Wayland runs as a client of Wayland";
    outcome = command_line { } wayland_desktop;
    expectation = "${wayland_arguments} --enable-features=WaylandWindowDecorations";
  }
  {
    name = "chromium on a desktop of X11 runs on the platform x11";
    outcome = command_line { } { display_protocol = "x11"; };
    expectation = "--ozone-platform=x11";
  }
  {
    name = "chromium without a desktop starts without an argument";
    outcome = command_line { } null;
    expectation = "";
  }
  {
    name = "chromium installs no extension and the dictionary of its region by default";
    outcome = {
      extensions = length default_settings.extensions;
      inherit (default_settings) dictionaries;
    };
    expectation = {
      extensions = 0;
      dictionaries = null;
    };
  }
  {
    name = "a dark theme starts chromium in its dark mode";
    outcome = themed_command_line { };
    expectation = "--force-dark-mode";
  }
  {
    name = "a light theme of the exception of its node retains chromium light";
    outcome = themed_command_line { theme.mode = "light_mode"; };
    expectation = "";
  }
  {
    name = "chromium takes the dictionary of the language of its region";
    outcome = entry_paths "files" regional_browser.realization.home;
    expectation = map extension_path default_settings.extensions ++ [
      "${dictionary_directory}/de-DE-3-0.bdic"
    ];
  }
  {
    name = "the default browser chromium states its command in BROWSER";
    outcome = session_variables (browser { }).realization.home;
    expectation = [
      {
        name = "BROWSER";
        value = "chromium";
        separator = null;
      }
    ];
  }
  {
    name = "a browser the node does not name default states no BROWSER";
    outcome = session_variables (themed_browser { }).realization.home;
    expectation = [ ];
  }
  {
    name = "a package of chromium is a derivation, never a text";
    outcome = settings_errors { package = "chromium"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "chromium writes its extensions and dictionaries in its directory";
    outcome = home_paths {
      extensions = [ "extension" ];
      dictionaries = [ packages.hunspellDictsChromium.en_US ];
    } "files";
    expectation = [
      "${extension_directory}/extension.json"
      "${dictionary_directory}/en-US-10-1.bdic"
    ];
  }
  {
    name = "chromium installs the browser chromium for its user";
    outcome = program_names (browser { }).realization.home;
    expectation = [ "chromium" ];
  }
  {
    name = "chromium retains its configuration and its cache";
    outcome = persistent_paths { };
    expectation = [
      ".cache/chromium"
      ".config/chromium"
    ];
  }
  {
    name = "chromium names its command, its desktop entry and its media types";
    outcome = (browser { }).interface;
    expectation = {
      default_selection = true;
      aliases = { };
      application = {
        command = "chromium";
        media_types = [
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "x-scheme-handler/chrome"
          "text/html"
          "application/x-extension-htm"
          "application/x-extension-html"
          "application/x-extension-shtml"
          "application/xhtml+xml"
          "application/x-extension-xhtml"
          "application/x-extension-xht"
        ];
      };
    };
  }
  {
    name = "chromium offers Linux its desktop entry and the class of its window";
    outcome = (browser { }).realization.applications;
    expectation = [
      {
        command = "chromium";
        desktop_entry = "chromium-browser.desktop";
        window_class = "chromium-browser";
      }
    ];
  }
  {
    name = "chromium states the features it turns on in exactly one switch";
    outcome = command_line {
      command_line.features.activations = [ "Translate" ];
    } wayland_desktop;
    expectation =
      "${wayland_arguments}"
      + " --enable-features=Translate,WaylandWindowDecorations";
  }
  {
    name = "chromium states the features it turns off in exactly one switch";
    outcome = command_line {
      command_line.features.deactivations = [ "Translate" ];
    } null;
    expectation = "--disable-features=Translate";
  }
  {
    name = "an argument with features is an error of every user at its path";
    outcome = map error_path (argument_errors "--enable-features=Translate");
    expectation = [
      (arguments_path "alice")
      (arguments_path "bob")
    ];
  }
  {
    name = "an argument that disables features is an error as well";
    outcome = variants (argument_errors "--disable-features=Translate");
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "an argument that names no features is no error";
    outcome = argument_errors "--incognito";
    expectation = [ ];
  }
  {
    name = "the wrapper of chromium looks for no sandbox in a path of NixOS";
    outcome = match ".*/run/wrappers.*" (program { }).buildCommand;
    expectation = null;
  }
]
