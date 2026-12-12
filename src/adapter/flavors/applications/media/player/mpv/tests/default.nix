{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (cymenixos.appearance) palette_text;
  inherit (builtins)
    head
    length
    match
    readFile
    ;
  scripted_package = packages.mpv.override {
    scripts = [ packages.mpvScripts.mpris ];
  };
  inherit (packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    ;
  mpv = cymenixos.tree.nodes."flavors/applications/media/player".adapters.mpv;
  player = instance {
    applications.media.player.adapter = [ "mpv" ];
    key = "media.player.adapters.mpv";
  };
  inherit (player) contributions;
  inherit (player.interface) application;
  key = "media.player.adapters.mpv";
  theme_flavor.appearance.theme.adapter = "catppuccin";
  themed_player = instance {
    applications.media.player.adapter = [ "mpv" ];
    flavor = theme_flavor;
    inherit key;
  };
  exception.theme.palette.background = "#102030";
  excepted_player = instance {
    applications.media.player = {
      adapter = [ "mpv" ];
      appearance = exception;
    };
    flavor = theme_flavor;
    inherit key;
  };
  themeless_player = instance {
    applications.media.player = {
      adapter = [ "mpv" ];
      appearance = exception;
    };
    inherit key;
  };
  preferred_player = instance {
    applications.media.player.adapter = [ "mpv" ];
    flavor = theme_flavor;
    alice.applications.media.player.appearance = exception;
    inherit key;
  };
  declared_player = instance {
    applications.media.player = {
      adapter = [ "mpv" ];
      audio.tracks = "mixture";
      adapters.mpv = {
        scripts = [ packages.mpvScripts.mpris ];
        bindings = {
          h = "seek -5";
          l = "seek 5";
        };
        options.hwdec = "auto";
      };
    };
    inherit key;
  };
  filled_node = filling {
    type = mpv.port.settings;
    value = { };
  };
  filled_settings = filling {
    type = mpv.settings;
    value = { };
  };
  configuration_path = ".config/mpv/mpv.conf";
  configuration_source =
    stated_player: file_source configuration_path stated_player.contributions;
  template = readFile ../foreign_code/mpv.conf;
  background_placeholder = match "background-color='([^']*)'\n.*" template;
  theme_machine = fixture.machine { flavor = theme_flavor; };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  theme_palette = theme_machine.outcome.interfaces.${theme_path}.palette;
  exception_palette = theme_palette // exception.theme.palette;
  configuration_file =
    palette: "${writeText "mpv.conf" (palette_text palette template)}";
  receiver_path = record: record.receiver_path;
  absent_dependencies = {
    theme = null;
    fonts.text = null;
    directories = null;
    region = null;
  };
  implementation_source =
    {
      node_value ? { },
      dependencies ? { },
    }:
    let
      outcome = mpv.implementation {
        node = filling {
          type = mpv.port.settings;
          value = node_value;
        };
        settings = filled_settings;
        entries.adapter = "mpv";
        dependencies = absent_dependencies // dependencies;
      };
      values = fixture.implementation_values outcome;
    in
    {
      inherit (outcome) errors;
      files = entry_paths "files" values;
      source =
        if entry_paths "files" values == [ ] then
          null
        else
          file_source configuration_path values;
    };
  configuration_text = text: "${writeText "mpv.conf" text}";
  font.family = "Fixture Sans";
  font_text = ''
    osd-font='Fixture Sans'
    sub-font='Fixture Sans'
  '';
  directories.paths.screenshots = "Pictures/screenshots";
  region = {
    language.tag = "de-DE";
    fallback_languages = [
      "en_US"
      "fr_FR.UTF-8"
    ];
  };
  language_text = ''
    alang=de-DE,en-US,fr-FR
    slang=de-DE,en-US,fr-FR
  '';
  plain_outcome = {
    errors = [ ];
    files = [ ];
    source = null;
  };
  settings_errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = mpv.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a flavor with mpv as the player of media assembles";
    outcome = player.errors;
    expectation = [ ];
  }
  {
    name = "mpv fills the home of its user and nothing else";
    outcome = map receiver_path player.records;
    expectation = [ [ "preferences" ] ];
  }
  {
    name = "mpv installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "mpv-with-scripts" ];
  }
  {
    name = "mpv without settings and a theme keeps its own configuration";
    outcome = entry_paths "files" contributions;
    expectation = [ ];
  }
  {
    name = "a flavor with a theme of the appearance beside mpv assembles";
    outcome = themed_player.errors;
    expectation = [ ];
  }
  {
    name = "the theme adds the configuration of the colors of mpv";
    outcome = entry_paths "files" themed_player.contributions;
    expectation = [ ".config/mpv/mpv.conf" ];
  }
  {
    name = "declared bindings, options and a mixture of tracks reach the files of mpv";
    outcome =
      let
        inherit (declared_player) contributions;
      in
      {
        paths = entry_paths "files" contributions;
        bindings = file_source ".config/mpv/input.conf" contributions;
        options = file_source configuration_path contributions;
      };
    expectation = {
      paths = [
        ".config/mpv/mpv.conf"
        ".config/mpv/input.conf"
        ".config/mpv/scripts/merge-audio-tracks.lua"
      ];
      bindings = "${writeText "input.conf" "h seek -5\nl seek 5\n"}";
      options = "${writeText "mpv.conf" "hwdec=auto\n"}";
    };
  }
  {
    name = "mpv plays one audio track at a time and has no scripts by default";
    outcome = {
      inherit (filled_node.audio) tracks;
      inherit (filled_settings) scripts bindings options;
    };
    expectation = {
      tracks = "selection";
      scripts = [ ];
      bindings = { };
      options = { };
    };
  }
  {
    name = "declared scripts reach the package of mpv";
    outcome =
      let
        programs = contribution.values [ "programs" ] declared_player.contributions;
        package = head programs;
      in
      package.drvPath;
    expectation = scripted_package.drvPath;
  }
  {
    name = "the background of the palette is the background of mpv";
    outcome = {
      source = configuration_source themed_player;
      placeholder = background_placeholder;
    };
    expectation = {
      source = configuration_file theme_palette;
      placeholder = [ "@background@" ];
    };
  }
  {
    name = "an exception at the player wins over the palette of the theme";
    outcome = configuration_source excepted_player;
    expectation = configuration_file exception_palette;
  }
  {
    name = "alice states the exception in her preferences";
    outcome = configuration_source preferred_player;
    expectation = configuration_file exception_palette;
  }
  {
    name = "an exception without a theme of the flavor is an error of its concern";
    outcome = map (stated_error: stated_error.variant) themeless_player.errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
  {
    name = "mpv starts from its desktop entry and opens sixteen types of video";
    outcome = {
      inherit (application) command desktop_entry;
      count = length application.media_types;
    };
    expectation = {
      command = "mpv";
      desktop_entry = "mpv.desktop";
      count = 16;
    };
  }
  {
    name = "the text font of the person is the font of the display and the subtitles of mpv";
    outcome = implementation_source { dependencies.fonts.text = font; };
    expectation = {
      errors = [ ];
      files = [ configuration_path ];
      source = configuration_text font_text;
    };
  }
  {
    name = "the exception of the font at the player replaces its family";
    outcome = implementation_source {
      dependencies.fonts.text = font;
      node_value.appearance.fonts.text.family = "sans-serif";
    };
    expectation = {
      errors = [ ];
      files = [ configuration_path ];
      source = configuration_text ''
        osd-font='sans-serif'
        sub-font='sans-serif'
      '';
    };
  }
  {
    name = "an absence of the font at the player leaves mpv its own font";
    outcome = implementation_source {
      dependencies.fonts.text = font;
      node_value.appearance.fonts.text.presence = "absence";
    };
    expectation = plain_outcome;
  }
  {
    name = "screenshots go to the collection of screenshots of the person";
    outcome = implementation_source { dependencies = { inherit directories; }; };
    expectation = {
      errors = [ ];
      files = [ configuration_path ];
      source = configuration_text ''
        screenshot-dir='~/Pictures/screenshots'
      '';
    };
  }
  {
    name = "screenshots stay in the working directory where the player states it";
    outcome = implementation_source {
      dependencies = { inherit directories; };
      node_value.screenshots.directory = "working_directory";
    };
    expectation = plain_outcome;
  }
  {
    name = "the languages of the region choose the audio and the subtitles of mpv";
    outcome = implementation_source { dependencies = { inherit region; }; };
    expectation = {
      errors = [ ];
      files = [ configuration_path ];
      source = configuration_text language_text;
    };
  }
  {
    name = "an absence of the languages at the player leaves the tracks to mpv";
    outcome = implementation_source {
      dependencies = { inherit region; };
      node_value.languages = "absence";
    };
    expectation = plain_outcome;
  }
  {
    name = "mpv without a font, directories and a region writes no configuration";
    outcome = implementation_source { };
    expectation = plain_outcome;
  }
  {
    name = "the package of mpv is a derivation, never a text";
    outcome = settings_errors { package = "mpv"; };
    expectation = [ "type_mismatch" ];
  }
]
