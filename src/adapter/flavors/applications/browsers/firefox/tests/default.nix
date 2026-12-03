{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    attrNames
    fromJSON
    head
    length
    match
    readFile
    unsafeDiscardStringContext
    ;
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
  preference_text =
    stated_contributions:
    readFile (file_source preferences_path stated_contributions);
  preference_value =
    name: stated_contributions:
    let
      captures = match ".*user_pref[(]\"${name}\", ([^)]*)[)];.*" (
        preference_text stated_contributions
      );
    in
    if captures == null then null else head captures;
  policies =
    stated_contributions:
    let
      browser_program = head (
        contribution.values [ "programs" ] stated_contributions
      );
      policy_text = fixture.referenced_text "policies[.]json" browser_program.buildCommand;
    in
    (fromJSON (unsafeDiscardStringContext policy_text)).policies;
  connector_presence =
    settings:
    let
      browser_program = head (
        contribution.values [ "programs" ] (contributions settings)
      );
    in
    match ".*gnome-browser-connector.*" browser_program.buildCommand != null;
  language_packs =
    stated_contributions:
    attrNames (policies stated_contributions).ExtensionSettings or { };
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
  host_absence = {
    native_messaging_hosts = [ ];
  };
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
    name = "firefox has one host of native messaging by default";
    outcome = length default_settings.native_messaging_hosts;
    expectation = 1;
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
    outcome = preference_value "browser.places.importBookmarksHTML" (contributions {
      bookmarks = [ bookmark ];
    });
    expectation = "true";
  }
  {
    name = "the name of the profile is the name in the list of the profiles";
    outcome =
      match ".*Name=work\n.*" (
        readFile (source profile_list_path { profile_name = "work"; })
      ) != null;
    expectation = true;
  }
  {
    name = "firefox installs the language pack of the language of its region";
    outcome = {
      packs = language_packs regional_browser.contributions;
      locale = preference_value "intl.locale.requested" regional_browser.contributions;
    };
    expectation = {
      packs = [ "langpack-de@firefox.mozilla.org" ];
      locale = "\"de-DE\"";
    };
  }
  {
    name = "the language packs of the settings replace those of the region";
    outcome = language_packs (contributions {
      language_packs = [ "fr" ];
    });
    expectation = [ "langpack-fr@firefox.mozilla.org" ];
  }
  {
    name = "firefox without a region installs no language pack";
    outcome = language_packs (contributions { });
    expectation = [ ];
  }
  {
    name = "the host of native messaging of GNOME reaches the browser, and none where left out";
    outcome = {
      default_host = connector_presence { };
      host_absence = connector_presence host_absence;
    };
    expectation = {
      default_host = true;
      host_absence = false;
    };
  }
  {
    name = "the profile alice prefers leaves bob the profile of the flavor";
    outcome =
      match ".*Name=default\n.*" (
        readFile (file_source profile_list_path bob_browser.contributions)
      ) != null;
    expectation = true;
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
    outcome = {
      content = preference_value "browser.theme.content-theme" (
        themed_contributions { }
      );
      toolbar = preference_value "browser.theme.toolbar-theme" (
        themed_contributions { }
      );
    };
    expectation = {
      content = "0";
      toolbar = "0";
    };
  }
  {
    name = "a light theme of the exception of its node makes firefox light";
    outcome = preference_value "browser.theme.content-theme" (themed_contributions {
      theme.mode = "light_mode";
    });
    expectation = "1";
  }
]
