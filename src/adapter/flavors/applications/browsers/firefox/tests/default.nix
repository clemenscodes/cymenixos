{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    concatStringsSep
    head
    length
    listToAttrs
    match
    readFile
    removeAttrs
    replaceStrings
    split
    storeDir
    ;
  inherit (cymenixos.packages) firefox lib writeText;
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
    default_browser = "daily_browser";
    daily_browser = {
      adapter = "firefox";
      adapters.firefox = settings;
    };
  };
  browser =
    settings:
    instance {
      applications.browsers = browser_set settings;
      key = "browsers.daily_browser";
    };
  contributions = settings: (browser settings).contributions;
  themed_browser =
    exception:
    instance {
      applications.browsers = {
        daily_browser = {
          adapter = "firefox";
          appearance = exception;
        };
      };
      flavor.appearance.theme.adapter = "catppuccin";
      key = "browsers.daily_browser";
    };
  themed_contributions = exception: (themed_browser exception).contributions;
  regional_browser = instance {
    applications.browsers = browser_set { };
    flavor.region = {
      adapter = "glibc";
      language = "de_DE.UTF-8";
    };
    key = "browsers.daily_browser";
  };
  preference_source =
    stated_contributions: file_source preferences_path stated_contributions;
  preference_file =
    lines: writeText "user.js" (concatStringsSep "\n" lines + "\n");
  scope_line = ''user_pref("extensions.autoDisableScopes", 0);'';
  theme_lines = mode: [
    ''user_pref("browser.theme.content-theme", ${mode});''
    ''user_pref("browser.theme.toolbar-theme", ${mode});''
    scope_line
  ];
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
  region_lines = [
    scope_line
    ''user_pref("intl.locale.requested", "de-DE");''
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
  bob_browser = instance {
    applications.browsers = browser_set { };
    key = "browsers.daily_browser";
    user = "bob";
    alice.applications.browsers.daily_browser.adapters.firefox.profile_name =
      "work";
  };
in
[
  {
    name = "a machine whose flavor names firefox assembles without errors";
    outcome = map cymenixos.error.description (browser { }).errors;
    expectation = [ ];
  }
  {
    name = "firefox places its profile and its preferences in the home";
    outcome = home_paths { } "files";
    expectation = [
      ".config/mozilla/firefox/profiles.ini"
      ".config/mozilla/firefox/default/user.js"
      ".config/mozilla/firefox/default/search.json.mozlz4"
      ".config/mozilla/firefox/default/chrome/userContent.css"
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
      inherit ((browser { }).interface.application) command desktop_entry;
      media_types = length (browser { }).interface.application.media_types;
    };
    expectation = {
      command = "firefox";
      desktop_entry = "firefox.desktop";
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
]
