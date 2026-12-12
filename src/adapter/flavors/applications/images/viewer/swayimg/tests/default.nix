{ cymenixos, platform }:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    head
    length
    readFile
    replaceStrings
    ;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    implementation_values
    ;
  swayimg =
    cymenixos.tree.nodes."flavors/applications/images/viewer".adapters.swayimg;
  viewer = instance {
    applications.images.viewer.adapter = [ "swayimg" ];
    key = "images.viewer.adapters.swayimg";
  };
  inherit (viewer) contributions;
  declared_viewer = instance {
    applications.images.viewer = {
      adapter = [ "swayimg" ];
      input.keyboard.bindings.style = "vim_style";
      adapters.swayimg.listing.adjacent_files = "presence";
    };
    flavor.input.keyboard = {
      adapter = "xkb";
      layout = "de";
    };
    key = "images.viewer.adapters.swayimg";
  };
  initialization_source =
    stated_viewer:
    fixture.file_source ".config/swayimg/init.lua" stated_viewer.contributions;
  initialization_file = text: "${writeText "init.lua" text}";
  vim_keys = readFile ../foreign_code/vim_keys.lua;
  inherit (viewer.interface) application;
  palette = {
    background = "#000000";
    foreground = "#ffffff";
    accent = "#0000ff";
    selection = "#111111";
    surface = "#222222";
    border = "#33333380";
  };
  palette_colors = ''
    swayimg.viewer.set_window_background(0xff000000)
    swayimg.viewer.mark_color = 0x80333333
    swayimg.gallery.window_color = 0xff000000
    swayimg.gallery.selected_color = 0xff111111
    swayimg.gallery.unselected_color = 0xff222222
    swayimg.gallery.border_color = 0xff0000ff
    swayimg.text.color = 0xffffffff
  '';
  font = {
    family = "Fixture Sans";
    size = 12;
  };
  font_lines = ''
    swayimg.text.font = "Fixture Sans"
    swayimg.text.size = 16
  '';
  outcome =
    {
      node_value ? { },
      theme ? null,
      text_font ? null,
      keyboard ? null,
    }:
    swayimg.implementation {
      node = filling {
        type = swayimg.port.settings;
        value = node_value;
      };
      settings = filling {
        type = swayimg.settings;
        value = { };
      };
      entries.adapter = "swayimg";
      dependencies = {
        inherit theme keyboard;
        fonts.text = text_font;
      };
    };
  outcome_source =
    arguments:
    file_source ".config/swayimg/init.lua" (
      implementation_values (outcome arguments)
    );
  error_variants =
    arguments: map (stated_error: stated_error.variant) (outcome arguments).errors;
  vim_keyboard.bindings.style = "vim_style";
  receiver_path = record: record.receiver_path;
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = swayimg.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with swayimg as the viewer of images assembles";
    outcome = viewer.errors;
    expectation = [ ];
  }
  {
    name = "swayimg fills the home of its user and nothing else";
    outcome = map receiver_path viewer.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "swayimg installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "swayimg" ];
  }
  {
    name = "swayimg places its configuration and its desktop entry in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/swayimg/init.lua"
      ".local/share/applications/swayimg.desktop"
    ];
  }
  {
    name = "swayimg starts from its own desktop entry";
    outcome = {
      inherit (application) command desktop_entry;
    };
    expectation = {
      command = "swayimg";
      desktop_entry = "swayimg.desktop";
    };
  }
  {
    name = "swayimg opens thirteen media types of images, JPEG first";
    outcome = {
      first_type = head application.media_types;
      count = length application.media_types;
    };
    expectation = {
      first_type = "image/jpeg";
      count = 13;
    };
  }
  {
    name = "the package of swayimg is a derivation, never a text";
    outcome = settings_errors { package = "swayimg"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "swayimg keeps its own keys and list by default";
    outcome = initialization_source viewer;
    expectation = initialization_file "";
  }
  {
    name = "swayimg loads the adjacent files and moves with the keys of vim where stated";
    outcome = initialization_source declared_viewer;
    expectation = initialization_file (
      "swayimg.imagelist.adjacent = true\n" + vim_keys
    );
  }
  {
    name = "swayimg colours its windows, its gallery and its text with the palette of the theme";
    outcome = outcome_source { theme = { inherit palette; }; };
    expectation = initialization_file palette_colors;
  }
  {
    name = "an exception of the theme replaces one colour of swayimg alone";
    outcome = outcome_source {
      theme = { inherit palette; };
      node_value.appearance.theme.palette.accent = "#ff0000";
    };
    expectation = initialization_file (
      replaceStrings [ "0xff0000ff" ] [ "0xffff0000" ] palette_colors
    );
  }
  {
    name = "swayimg keeps its own colours where the node declines the theme";
    outcome = outcome_source {
      theme = { inherit palette; };
      node_value.appearance.theme.presence = "absence";
    };
    expectation = initialization_file "";
  }
  {
    name = "swayimg writes its text in the font of text, its size in pixels";
    outcome = outcome_source { text_font = font; };
    expectation = initialization_file font_lines;
  }
  {
    name = "swayimg keeps its own font where the node declines the font of text";
    outcome = outcome_source {
      text_font = font;
      node_value.appearance.fonts.text.presence = "absence";
    };
    expectation = initialization_file "";
  }
  {
    name = "an exception of the theme without a theme of the flavor is an error";
    outcome = error_variants {
      node_value.appearance.theme.palette.accent = "#ff0000";
    };
    expectation = [ "concern_absence" ];
  }
  {
    name = "swayimg moves with the keys of vim where the keyboard states their style";
    outcome = outcome_source { keyboard = vim_keyboard; };
    expectation = initialization_file vim_keys;
  }
  {
    name = "a stated style of the keys wins over the style of the keyboard";
    outcome = outcome_source {
      keyboard = vim_keyboard;
      node_value.input.keyboard.bindings.style = "standard_style";
    };
    expectation = initialization_file "";
  }
  {
    name = "swayimg keeps its own keys where the node declines the keyboard";
    outcome = outcome_source {
      keyboard = vim_keyboard;
      node_value.input.keyboard.presence = "absence";
    };
    expectation = initialization_file "";
  }
  {
    name = "a style of the keys without a keyboard of the flavor is an error";
    outcome = error_variants {
      node_value.input.keyboard.bindings.style = "vim_style";
    };
    expectation = [ "concern_absence" ];
  }
]
