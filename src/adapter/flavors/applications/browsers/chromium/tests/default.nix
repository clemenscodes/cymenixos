{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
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
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    implementation_values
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
        default_browser = "daily_browser";
        daily_browser = {
          adapter = "chromium";
          adapters.chromium = settings;
        };
      };
      key = "browsers.daily_browser";
    };
  themed_browser =
    exception:
    instance {
      applications.browsers.daily_browser = {
        adapter = "chromium";
        adapters.chromium = no_extensions;
        appearance = exception;
      };
      flavor.appearance.theme.adapter = "catppuccin";
      key = "browsers.daily_browser";
    };
  regional_browser = instance {
    applications.browsers.daily_browser.adapter = "chromium";
    flavor.region = {
      adapter = "glibc";
      language = "de_DE.UTF-8";
    };
    key = "browsers.daily_browser";
  };
  dictionary_directory = ".config/chromium/Dictionaries";
  extension_directory = ".config/chromium/External Extensions";
  extension_path = extension: "${extension_directory}/${extension}.json";
  home_paths =
    settings: name:
    let
      inherit (browser settings) contributions;
    in
    entry_paths name contributions;
  persistent_paths =
    settings:
    contribution.values [
      "persistence"
      "directories"
    ] (browser settings).contributions;
  program =
    settings:
    head (contribution.values [ "programs" ] (browser settings).contributions);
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
        collection.default_browser = null;
        entries.browser = "daily_browser";
        dependencies = {
          theme = null;
          region = null;
          inherit desktop;
        };
      };
    in
    head (contribution.values [ "programs" ] (implementation_values outcome));
  command_line =
    settings: desktop: browser_command_line (direct_program settings desktop);
  wayland_desktop.display_protocol = "wayland";
  wayland_arguments = "--ozone-platform=wayland --enable-wayland-ime";
  themed_command_line =
    exception:
    browser_command_line (
      head (
        contribution.values [ "programs" ] (themed_browser exception).contributions
      )
    );
  no_extensions = {
    extensions = [ ];
  };
  brave = {
    distribution = "brave";
    extensions = [ "extension" ];
    dictionaries = [ ];
  };
  arguments_path = user: [
    "preferences"
    user
    "flavors"
    "console"
    "applications"
    "browsers"
    "daily_browser"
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
    name = "chromium takes the distribution chromium by default";
    outcome = default_settings.distribution;
    expectation = "chromium";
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
    name = "chromium installs nine extensions and the dictionary of its region by default";
    outcome = {
      extensions = length default_settings.extensions;
      inherit (default_settings) dictionaries;
    };
    expectation = {
      extensions = 9;
      dictionaries = null;
    };
  }
  {
    name = "a dark theme starts chromium in its dark mode";
    outcome = themed_command_line { };
    expectation = "--force-dark-mode";
  }
  {
    name = "a light theme of the exception of its node keeps chromium light";
    outcome = themed_command_line { theme.mode = "light_mode"; };
    expectation = "";
  }
  {
    name = "chromium takes the dictionary of the language of its region";
    outcome = entry_paths "files" regional_browser.contributions;
    expectation = map extension_path default_settings.extensions ++ [
      "${dictionary_directory}/de-DE-3-0.bdic"
    ];
  }
  {
    name = "the default browser chromium states its command in BROWSER";
    outcome = session_variables (browser { }).contributions;
    expectation = [
      {
        name = "BROWSER";
        value = "chromium";
        separator = null;
      }
    ];
  }
  {
    name = "the default browser brave states brave in BROWSER";
    outcome = session_variables (browser brave).contributions;
    expectation = [
      {
        name = "BROWSER";
        value = "brave";
        separator = null;
      }
    ];
  }
  {
    name = "a browser the collection does not name default states no BROWSER";
    outcome = session_variables (themed_browser { }).contributions;
    expectation = [ ];
  }
  {
    name = "a distribution other than chromium and brave is no setting";
    outcome = settings_errors { distribution = "vivaldi"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a package of chromium is a derivation, never a text";
    outcome = settings_errors { package = "chromium"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "chromium places its extensions and dictionaries in its directory";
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
    outcome = program_names (browser { }).contributions;
    expectation = [ "chromium" ];
  }
  {
    name = "chromium keeps its configuration and its cache";
    outcome = persistent_paths { };
    expectation = [
      ".cache/chromium"
      ".config/chromium"
    ];
  }
  {
    name = "chromium names its command, its desktop entry and its media types";
    outcome = (browser { }).interface;
    expectation.application = {
      command = "chromium";
      desktop_entry = "chromium-browser.desktop";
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
    name = "brave joins its own features to those of its settings";
    outcome = command_line { distribution = "brave"; } wayland_desktop;
    expectation =
      wayland_arguments
      + " --enable-features=AcceleratedVideoDecodeLinuxGL"
      + ",AcceleratedVideoEncoder,WaylandWindowDecorations"
      + " --disable-features=OutdatedBuildDetector"
      + ",UseChromeOSDirectVideoDecoder";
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
  {
    name = "brave keeps its files below the directory of Brave";
    outcome = home_paths brave "files";
    expectation = [
      ".config/BraveSoftware/Brave-Browser/External Extensions/extension.json"
    ];
  }
  {
    name = "brave keeps its configuration and its cache";
    outcome = persistent_paths brave;
    expectation = [
      ".cache/BraveSoftware"
      ".config/BraveSoftware"
    ];
  }
  {
    name = "brave names its command and its desktop entry";
    outcome = {
      inherit ((browser brave).interface.application) command desktop_entry;
    };
    expectation = {
      command = "brave";
      desktop_entry = "brave-browser.desktop";
    };
  }
]
