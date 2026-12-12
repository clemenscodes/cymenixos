{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    concatStringsSep
    head
    length
    listToAttrs
    match
    convertHash
    hashString
    readFile
    removeAttrs
    replaceStrings
    split
    storeDir
    toJSON
    unsafeDiscardStringContext
    ;
  inherit (cymenixos.packages)
    callPackage
    firefox
    hunspellDicts
    lib
    symlinkJoin
    writeText
    ;
  inherit (lib) optionalAttrs;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    file_source
    program_names
    session_variables
    ;
  browser_node = cymenixos.tree.nodes."flavors/applications/browsers";
  adapter = browser_node.adapters.firefox;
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
  browser_set = settings: {
    default_browser = "firefox";
    adapter = [ "firefox" ];
    adapters.firefox = settings;
  };
  browser =
    settings:
    instance {
      applications.browsers = browser_set settings;
      key = "browsers.adapters.firefox";
    };
  contributions = settings: (browser settings).contributions;
  themed_browser =
    exception:
    instance {
      applications.browsers = {
        adapter = [ "firefox" ];
        appearance = exception;
      };
      flavor.appearance.theme.adapter = "catppuccin";
      key = "browsers.adapters.firefox";
    };
  themed_contributions = exception: (themed_browser exception).contributions;
  theme_machine = fixture.machine {
    flavor.appearance.theme.adapter = "catppuccin";
  };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  theme_palette = theme_machine.outcome.interfaces.${theme_path}.palette;
  chrome_template = readFile ../foreign_code/userChrome.css;
  chrome_file =
    palette:
    writeText "userChrome.css" (
      cymenixos.appearance.palette_text palette chrome_template
    );
  chrome_path = "${profile_directory}/chrome/userChrome.css";
  chrome_source = file_source chrome_path;
  fonted_contributions =
    exception:
    (instance {
      applications.browsers = {
        adapter = [ "firefox" ];
        appearance = exception;
      };
      flavor.appearance.fonts = {
        text.adapter = "iosevka_nerd_font";
        monospace.adapter = "iosevka_nerd_font";
        serif.adapter = "dejavu_serif";
      };
      key = "browsers.adapters.firefox";
    }).contributions;
  font_lines = monospace_size: [
    scope_line
    ''user_pref("font.default.x-western", "sans-serif");''
    ''user_pref("font.name.monospace.x-western", "Iosevka Nerd Font Mono");''
    ''user_pref("font.name.sans-serif.x-western", "Iosevka Nerd Font");''
    ''user_pref("font.name.serif.x-western", "DejaVu Serif");''
    ''user_pref("font.size.monospace.x-western", ${monospace_size});''
    ''user_pref("font.size.variable.x-western", 16);''
  ];
  font_absence = {
    presence = "absence";
  };
  regional_instance =
    exception: settings:
    instance {
      applications.browsers = browser_set settings // {
        region = exception;
      };
      flavor.region = {
        adapter = "glibc";
        language = "de_DE.UTF-8";
      };
      key = "browsers.adapters.firefox";
    };
  regional_browser = regional_instance { } { };
  regional_contributions =
    exception: settings: (regional_instance exception settings).contributions;
  preference_source =
    stated_contributions: file_source preferences_path stated_contributions;
  preference_file =
    lines: writeText "user.js" (concatStringsSep "\n" lines + "\n");
  scope_line = ''user_pref("extensions.autoDisableScopes", 0);'';
  mode_lines = mode: [
    ''user_pref("browser.theme.content-theme", ${mode});''
    ''user_pref("browser.theme.toolbar-theme", ${mode});''
    scope_line
  ];
  stylesheet_line = ''user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'';
  theme_lines = mode: mode_lines mode ++ [ stylesheet_line ];
  bookmark_template = readFile ../foreign_code/bookmarks.html;
  bookmark_anchor = concatStringsSep " " [
    ''<A HREF="https://example.org"''
    ''ADD_DATE="1" LAST_MODIFIED="1">Example</A>''
  ];
  bookmark_line = "  <DT>${bookmark_anchor}";
  bookmark_file = writeText "bookmarks.html" (
    replaceStrings [ "@bookmarks@" ] [ bookmark_line ] bookmark_template
  );
  bookmark_lines = [
    ''user_pref("browser.bookmarks.file", "${bookmark_file}");''
    ''user_pref("browser.places.importBookmarksHTML", true);''
    scope_line
  ];
  dictionary_tree = symlinkJoin {
    name = "firefox-dictionaries";
    paths = [ hunspellDicts.de_DE ];
  };
  locale_line = tag: ''user_pref("intl.locale.requested", "${tag}");'';
  region_lines = [
    scope_line
    (locale_line "de-DE")
    ''user_pref("spellchecker.dictionary", "de-DE");''
    ''user_pref("spellchecker.dictionary_path", "${dictionary_tree}/share/hunspell");''
  ];
  browser_program =
    stated_contributions:
    head (contribution.values [ "programs" ] stated_contributions);
  release = head (split "-" firefox.version);
  release_directory =
    "https://releases.mozilla.org/pub/firefox/releases/"
    + "${release}/linux-x86_64/xpi";
  pack_policy = language: {
    name = "langpack-${language}@firefox.mozilla.org";
    value = {
      installation_mode = "normal_installed";
      install_url = "${release_directory}/${language}.xpi";
    };
  };
  pack_policies =
    languages:
    optionalAttrs (languages != [ ]) {
      ExtensionSettings = listToAttrs (map pack_policy languages);
    };
  pack_arguments = languages: arguments: {
    extraPolicies =
      removeAttrs arguments.extraPolicies [ "ExtensionSettings" ]
      // pack_policies languages;
  };
  pack_browser =
    languages: stated_contributions:
    (browser_program stated_contributions).override (pack_arguments languages);
  browser_derivation =
    stated_contributions: (browser_program stated_contributions).drvPath;
  pack_derivation =
    languages: stated_contributions:
    (pack_browser languages stated_contributions).drvPath;
  pack_contributions = contributions { language_packs = [ "fr" ]; };
  profile_list = name: ''
    [General]
    StartWithLastProfile=1
    Version=2

    [Profile0]
    Default=1
    IsRelative=1
    Name=${name}
    Path=default
  '';
  profile_file = name: writeText "profiles.ini" (profile_list name);
  messaging_host = derivation {
    name = "messaging-host";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  host_pattern = ".*${storeDir}/[a-z0-9]{32}-messaging-host.*";
  host_presence =
    settings:
    match host_pattern (browser_program (contributions settings)).buildCommand
    != null;
  home_paths = settings: name: entry_paths name (contributions settings);
  persistent_paths =
    settings:
    contribution.values [
      "persistence"
      "directories"
    ] (contributions settings);
  source = path: settings: file_source path (contributions settings);
  addon = derivation {
    name = "extension";
    system = "x86_64-linux";
    builder = "/bin/sh";
    addonId = "extension@example.org";
  };
  first_link = head (
    contribution.values [ "links" ] (contributions {
      extensions = [ addon ];
    })
  );
  extension_directory =
    "/nix/store/[a-z0-9]+-extension/share/mozilla/extensions/"
    + "[{]ec8030f7-c20a-464f-9b0e-13a3a9e97384[}]";
  bookmark = {
    name = "Example";
    address = "https://example.org";
  };
  profile_directory = ".config/mozilla/firefox/default";
  preferences_path = "${profile_directory}/user.js";
  addon_file = "extension@example.org.xpi";
  extension_link_path = "${profile_directory}/extensions/${addon_file}";
  profile_list_path = ".config/mozilla/firefox/profiles.ini";
  policy_file =
    policies:
    writeText "policies.json" (toJSON {
      inherit policies;
    });
  policy_presence =
    policies: settings:
    let
      policy_path = unsafeDiscardStringContext "${policy_file policies}";
      build_command = (browser_program (contributions settings)).buildCommand;
    in
    match ".*${policy_path}.*" build_command != null;
  locked = value: {
    Value = value;
    Status = "locked";
  };
  resolver = "https://dns.example.org/dns-query";
  declared_settings = {
    privacy = {
      telemetry = false;
      tracking_protection = {
        presence = true;
        categories = [ "fingerprinting" ];
      };
    };
    name_resolution.encryption = {
      presence = true;
      inherit resolver;
    };
    passwords.manager = false;
    startup.page = "previous_session";
    layout.menu_bar.visibility = false;
    network.punycode = true;
  };
  declared_policies = {
    DisableTelemetry = true;
    EnableTrackingProtection = {
      Value = true;
      Fingerprinting = true;
      Locked = true;
    };
    DNSOverHTTPS = {
      Enabled = true;
      ProviderURL = resolver;
      Locked = true;
    };
    PasswordManagerEnabled = false;
    Homepage = {
      StartPage = "previous-session";
      Locked = true;
    };
    DisplayMenuBar = "default-off";
    Preferences."network.IDN_show_punycode" = locked true;
  };
  search_path = "${profile_directory}/search.json.mozlz4";
  search_settings.search = {
    default_engine = "ddg";
    engines = {
      ddg = { };
      Example = {
        address = "https://example.org/search";
        parameters.q = "{searchTerms}";
        aliases = [ "ex" ];
      };
    };
  };
  disclaimer = readFile ../foreign_code/search_disclaimer.txt;
  engine_hash = convertHash {
    hash = hashString "sha256" "defaultddg${disclaimer}";
    hashAlgo = "sha256";
    toHashFormat = "base64";
  };
  search_document = {
    version = 12;
    engines = [
      {
        id = "Example";
        _name = "Example";
        _isAppProvided = false;
        _metaData = { };
        _loadPath = "[cymenixos]/flavors.applications.browsers/firefox/Example";
        _urls = [
          {
            template = "https://example.org/search";
            params = [
              {
                name = "q";
                value = "{searchTerms}";
              }
            ];
          }
        ];
        _definedAliases = [ "ex" ];
      }
      {
        id = "ddg";
        _isAppProvided = true;
        _metaData = { };
      }
    ];
    metaData = {
      defaultEngineId = "ddg";
      defaultEngineIdHash = engine_hash;
      privateDefaultEngineId = "ddg";
      privateDefaultEngineIdHash = engine_hash;
      useSavedOrder = false;
    };
  };
  search_file = callPackage ../search_configuration {
    configuration = toJSON search_document;
  };
  alias_errors =
    variants
      (browser {
        search.engines.google.aliases = [
          "@g"
          "@google"
        ];
      }).errors;
  tracking_errors =
    variants
      (browser {
        privacy.tracking_protection.categories = [ "fingerprinting" ];
      }).errors;
  style_path = "${profile_directory}/chrome/userContent.css";
  style_settings.style.content = "body { }";
  style_lines = [
    scope_line
    stylesheet_line
  ];
  bob_browser = instance {
    applications.browsers = browser_set { };
    key = "browsers.adapters.firefox";
    user = "bob";
    alice.applications.browsers.adapters.firefox.profile_name = "work";
  };
in
[
  {
    name = "a machine whose flavor names firefox assembles without errors";
    outcome = map cymenixos.error.description (browser { }).errors;
    expectation = [ ];
  }
  {
    name = "firefox places its profile and its preferences, and no search and no style by default";
    outcome = home_paths { } "files";
    expectation = [
      ".config/mozilla/firefox/profiles.ini"
      ".config/mozilla/firefox/default/user.js"
    ];
  }
  {
    name = "firefox installs the browser firefox for its user";
    outcome = program_names (contributions { });
    expectation = [ "firefox" ];
  }
  {
    name = "firefox creates the directory of its profile";
    outcome = home_paths { } "directories";
    expectation = [ ".config/mozilla/firefox/default" ];
  }
  {
    name = "firefox keeps the directory of its profiles";
    outcome = persistent_paths { };
    expectation = [ ".config/mozilla" ];
  }
  {
    name = "firefox names its command, its desktop entry and its media types";
    outcome = {
      inherit ((browser { }).interface.application)
        command
        desktop_entry
        window_class
        ;
      media_types = length (browser { }).interface.application.media_types;
    };
    expectation = {
      command = "firefox";
      desktop_entry = "firefox.desktop";
      window_class = "firefox";
      media_types = 10;
    };
  }
  {
    name = "firefox names its profile default and takes the language packs of its region";
    outcome = {
      inherit (default_settings) profile_name language_packs;
    };
    expectation = {
      profile_name = "default";
      language_packs = null;
    };
  }
  {
    name = "firefox installs no extension and no bookmark by default";
    outcome = {
      inherit (default_settings) extensions bookmarks;
    };
    expectation = {
      extensions = [ ];
      bookmarks = [ ];
    };
  }
  {
    name = "firefox has no host of native messaging by default";
    outcome = length default_settings.native_messaging_hosts;
    expectation = 0;
  }
  {
    name = "a bookmark is an entry of the menu by default";
    outcome =
      (filling {
        type = adapter.settings.fields.bookmarks.type.element;
        value = bookmark;
      }).location;
    expectation = "menu";
  }
  {
    name = "a bookmark belongs to the menu or to the toolbar";
    outcome = settings_errors {
      bookmarks = [ (bookmark // { location = "sidebar"; }) ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a bookmark without its address misses a field";
    outcome = settings_errors { bookmarks = [ { name = "Example"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an extension of firefox is a derivation, never a text";
    outcome = settings_errors { extensions = [ "ublock" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an extension is linked into the extensions of the profile";
    outcome = first_link.path;
    expectation = extension_link_path;
  }
  {
    name = "an extension is linked to its file below the identifier of firefox";
    outcome = match (
      extension_directory + "/extension@example.org.xpi"
    ) first_link.target;
    expectation = [ ];
  }
  {
    name = "a bookmark makes firefox import the file of its bookmarks";
    outcome = preference_source (contributions {
      bookmarks = [ bookmark ];
    });
    expectation = "${preference_file bookmark_lines}";
  }
  {
    name = "the name of the profile is the name in the list of the profiles";
    outcome = source profile_list_path { profile_name = "work"; };
    expectation = "${profile_file "work"}";
  }
  {
    name = "firefox installs the language pack of the language of its region";
    outcome = {
      packs = browser_derivation regional_browser.contributions;
      locale = preference_source regional_browser.contributions;
    };
    expectation = {
      packs = pack_derivation [ "de" ] pack_contributions;
      locale = "${preference_file region_lines}";
    };
  }
  {
    name = "the language packs of the settings replace those of the region";
    outcome = browser_derivation pack_contributions;
    expectation = pack_derivation [ "fr" ] regional_browser.contributions;
  }
  {
    name = "firefox without a region installs no language pack";
    outcome = browser_derivation (contributions { });
    expectation = pack_derivation [ ] regional_browser.contributions;
  }
  {
    name = "a stated host of native messaging reaches the browser, and none by default";
    outcome = {
      stated_host = host_presence { native_messaging_hosts = [ messaging_host ]; };
      default_host = host_presence { };
    };
    expectation = {
      stated_host = true;
      default_host = false;
    };
  }
  {
    name = "the profile alice prefers leaves bob the profile of the flavor";
    outcome = file_source profile_list_path bob_browser.contributions;
    expectation = "${profile_file "default"}";
  }
  {
    name = "the default browser firefox states firefox in BROWSER";
    outcome = session_variables (contributions { });
    expectation = [
      {
        name = "BROWSER";
        value = "firefox";
        separator = null;
      }
    ];
  }
  {
    name = "a browser the collection does not name default states no BROWSER";
    outcome = session_variables (themed_contributions { });
    expectation = [ ];
  }
  {
    name = "a dark theme makes the pages and the toolbar of firefox dark";
    outcome = preference_source (themed_contributions { });
    expectation = "${preference_file (theme_lines "0")}";
  }
  {
    name = "a light theme of the exception of its node makes firefox light";
    outcome = preference_source (themed_contributions {
      theme.mode = "light_mode";
    });
    expectation = "${preference_file (theme_lines "1")}";
  }
  {
    name = "firefox states no policy by default, so firefox keeps its own behaviour";
    outcome = policy_presence { } { };
    expectation = true;
  }
  {
    name = "the declared privacy, resolver, passwords, startup and layout reach the policies";
    outcome = policy_presence declared_policies declared_settings;
    expectation = true;
  }
  {
    name = "a declared default engine and engines reach the search file of the profile";
    outcome = source search_path search_settings;
    expectation = "${search_file}";
  }
  {
    name = "an engine that firefox brings takes at most one alias";
    outcome = alias_errors;
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "categories of tracking protection without its presence are an error";
    outcome = tracking_errors;
    expectation = [
      "type_mismatch"
      "type_mismatch"
    ];
  }
  {
    name = "a declared style reaches userContent.css and turns on the style sheets of the profile";
    outcome = {
      style = source style_path style_settings;
      preferences = preference_source (contributions style_settings);
    };
    expectation = {
      style = "${writeText "userContent.css" "body { }"}";
      preferences = "${preference_file style_lines}";
    };
  }
  {
    name = "the palette of the theme reaches userChrome.css of the profile";
    outcome = chrome_source (themed_contributions { });
    expectation = "${chrome_file theme_palette}";
  }
  {
    name = "a colour of the exception of its node replaces the colour of the palette";
    outcome = chrome_source (themed_contributions {
      theme.palette.accent = "#ff0000";
    });
    expectation = "${chrome_file (theme_palette // { accent = "#ff0000"; })}";
  }
  {
    name = "firefox without a theme writes no userChrome.css and no style sheet preference";
    outcome = {
      files = home_paths { } "files";
      preferences = preference_source (contributions { });
    };
    expectation = {
      files = [
        ".config/mozilla/firefox/profiles.ini"
        ".config/mozilla/firefox/default/user.js"
      ];
      preferences = "${preference_file [ scope_line ]}";
    };
  }
  {
    name = "an absence of the theme of its node declines the mode and the palette";
    outcome =
      let
        absent_contributions = themed_contributions { theme.presence = "absence"; };
      in
      {
        files = entry_paths "files" absent_contributions;
        preferences = preference_source absent_contributions;
      };
    expectation = {
      files = [
        ".config/mozilla/firefox/profiles.ini"
        ".config/mozilla/firefox/default/user.js"
      ];
      preferences = "${preference_file [ scope_line ]}";
    };
  }
  {
    name = "the text, monospace and serif fonts reach the families and sizes of user.js";
    outcome = preference_source (fonted_contributions { });
    expectation = "${preference_file (font_lines "16")}";
  }
  {
    name = "a size of the exception of its node replaces the size of the font";
    outcome = preference_source (fonted_contributions {
      fonts.monospace.size = 10;
    });
    expectation = "${preference_file (font_lines "13")}";
  }
  {
    name = "an absence of every font of its node declines the font preferences";
    outcome = preference_source (fonted_contributions {
      fonts = {
        text = font_absence;
        monospace = font_absence;
        serif = font_absence;
      };
    });
    expectation = "${preference_file [ scope_line ]}";
  }
  {
    name = "a tag of the exception of the region replaces the language of firefox";
    outcome = {
      packs = browser_derivation (
        regional_contributions {
          language.tag = "fr-FR";
        } { }
      );
      locale = preference_source (
        regional_contributions {
          language.tag = "fr-FR";
        } { }
      );
    };
    expectation = {
      packs = pack_derivation [ "fr" ] regional_browser.contributions;
      locale = "${preference_file [
        scope_line
        (locale_line "fr-FR")
      ]}";
    };
  }
  {
    name = "an absence of the region declines the language, the packs and the dictionary";
    outcome = {
      packs = browser_derivation (
        regional_contributions {
          presence = "absence";
        } { }
      );
      locale = preference_source (
        regional_contributions {
          presence = "absence";
        } { }
      );
    };
    expectation = {
      packs = pack_derivation [ ] regional_browser.contributions;
      locale = "${preference_file [ scope_line ]}";
    };
  }
  {
    name = "stated dictionaries replace the dictionary of the region, and none states none";
    outcome = preference_source (
      regional_contributions { } {
        dictionaries = [ ];
      }
    );
    expectation = "${preference_file [
      scope_line
      (locale_line "de-DE")
    ]}";
  }
  {
    name = "an exception of the region without a region of the flavor is an error for each user";
    outcome =
      variants
        (instance {
          applications.browsers = browser_set { } // {
            region.language.tag = "fr-FR";
          };
          key = "browsers.adapters.firefox";
        }).errors;
    expectation = [
      "concern_absence"
      "concern_absence"
    ];
  }
]
