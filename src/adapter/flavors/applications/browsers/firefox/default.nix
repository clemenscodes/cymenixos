{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    convertHash
    elemAt
    foldl'
    genList
    hashString
    head
    length
    listToAttrs
    mapAttrs
    readFile
    replaceStrings
    split
    toJSON
    ;
  inherit (packages)
    callPackage
    firefox
    gnome-browser-connector
    lib
    nixos-icons
    writeText
    ;
  inherit (lib)
    concatMapStrings
    defaultTo
    escapeXML
    id
    min
    nameValuePair
    optional
    optionalAttrs
    ;
  inherit (lib.generators) toINI;
  inherit (structure) field list_field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications) browsers;
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  web_media_types = [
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
  configuration_directory = ".config/mozilla/firefox";
  profile_path = "default";
  profile_directory = "${configuration_directory}/${profile_path}";
  firefox_identifier = "{ec8030f7-c20a-464f-9b0e-13a3a9e97384}";
  addon_directory = "share/mozilla/extensions/${firefox_identifier}";
  wiki_search = "https://nixos.wiki/index.php?search={searchTerms}";
  releases = "https://releases.mozilla.org/pub/firefox/releases";
  user_content = ./foreign_code/userContent.css;
  default_search_engine = "ddg";
  locked_preference = value: {
    Value = value;
    Status = "locked";
  };
  fixed_policies = {
    DisableAppUpdate = true;
    DisableFirefoxStudies = true;
    DisableFirefoxAccounts = true;
    DisableTelemetry = true;
    DisableFormHistory = true;
    DisablePocket = true;
    DisableAccounts = true;
    DisableProfileImport = true;
    DisableFirefoxScreenshots = true;
    EnableTrackingProtection = {
      Value = true;
      Locked = true;
      Cryptomining = true;
      EmailTracking = true;
      Fingerprinting = true;
    };
    FirefoxHome = {
      Search = true;
      TopSites = false;
      SponsoredTopSites = false;
      Highlights = false;
      Pocket = false;
      SponsoredPocket = false;
      Snippets = false;
      Locked = true;
    };
    FirefoxSuggest = {
      WebSuggestions = false;
      SponsoredSuggestions = false;
      ImproveSuggest = false;
      Locked = true;
    };
    Homepage = {
      StartPage = "previous-session";
      Locked = true;
    };
    DNSOverHTTPS = {
      Enabled = true;
      ProviderURL = "https://adblock.dns.mullvad.net/dns-query";
      Locked = true;
    };
    PasswordManagerEnabled = false;
    PrimaryPassword = false;
    OfferToSaveLoginsDefault = false;
    OverrideFirstRunPage = "";
    OverridePostUpdatePage = "";
    DontCheckDefaultBrowser = true;
    DisplayMenuBar = "default-off";
    SearchBar = "unified";
    NoDefaultBookmarks = false;
    NetworkPrediction = false;
    Preferences = mapAttrs (_: locked_preference) {
      "accessibility.force_disabled" = 1;
      "browser.aboutConfig.showWarning" = false;
      "browser.aboutHomeSnippets.updateUrl" = "";
      "browser.crashReports.unsubmittedCheck.autoSubmit2" = false;
      "browser.selfsupport.url" = "";
      "browser.startup.homepage_override.mstone" = "ignore";
      "browser.startup.homepage_override.buildID" = "";
      "browser.tabs.firefox-view" = false;
      "browser.tabs.firefox-view-next" = false;
      "browser.urlbar.suggest.history" = true;
      "browser.urlbar.suggest.topsites" = true;
      "browser.translations.automaticallyPopup" = false;
      "dom.security.https_only_mode" = true;
      "extensions.htmlaboutaddons.recommendations.enabled" = false;
      "extensions.recommendations.themeRecommendationUrl" = "";
      "gfx.canvas.accelerated.cache-items" = 4096;
      "gfx.canvas.accelerated.cache-size" = 512;
      "gfx.content.skia-font-cache-size" = 20;
      "network.dns.disablePrefetch" = false;
      "network.dns.disablePrefetchFromHTTPS" = false;
      "network.http.max-connections" = 1800;
      "network.http.max-persistent-connections-per-server" = 10;
      "network.http.max-urgent-start-excessive-connections-per-host" = 5;
      "network.http.pacing.requests.enabled" = false;
      "network.IDN_show_punycode" = true;
      "network.predictor.enabled" = false;
      "network.prefetch-next" = false;
      "signon.management.page.breach-alerts.enabled" = false;
    };
  };
  icon_directory = "${nixos-icons}/share/icons/hicolor/scalable/apps";
  nix_icon = "file://${icon_directory}/nix-snowflake.svg";
  engine_directory = "[cymenixos]/flavors.applications.browsers/firefox";
  custom_engine =
    identifier: engine:
    {
      id = identifier;
      _name = identifier;
      _isAppProvided = false;
      _metaData = { };
      _loadPath = "${engine_directory}/${identifier}";
    }
    // engine;
  search_engines = [
    (custom_engine "MyNixOS" {
      _urls = [
        {
          template = "https://mynixos.com/search";
          params = [ (nameValuePair "q" "{searchTerms}") ];
        }
      ];
      _iconMapObj."16" = nix_icon;
      _definedAliases = [ "mnix" ];
    })
    (custom_engine "Nix Packages" {
      _urls = [
        {
          template = "https://search.nixos.org/packages";
          params = [
            (nameValuePair "type" "packages")
            (nameValuePair "query" "{searchTerms}")
          ];
        }
      ];
      _iconMapObj."16" = nix_icon;
      _definedAliases = [ "nix" ];
    })
    (custom_engine "NixOS Wiki" {
      _urls = [ { template = wiki_search; } ];
      _iconMapObj."16" = "https://nixos.wiki/favicon.png";
      _updateInterval = 86400000;
      _definedAliases = [ "nw" ];
    })
    {
      id = default_search_engine;
      _isAppProvided = true;
      _metaData = { };
    }
    {
      id = "google";
      _isAppProvided = true;
      _metaData = {
        hidden = true;
        alias = "@g";
      };
    }
  ];
  disclaimer = readFile ./foreign_code/search_disclaimer.txt;
  hash_source = "${profile_path}${default_search_engine}${disclaimer}";
  default_engine_hash = convertHash {
    hash = hashString "sha256" hash_source;
    hashAlgo = "sha256";
    toHashFormat = "base64";
  };
  search_file = callPackage ./search_configuration {
    configuration = toJSON {
      version = 12;
      engines = search_engines;
      metaData = {
        defaultEngineId = default_search_engine;
        defaultEngineIdHash = default_engine_hash;
        privateDefaultEngineId = default_search_engine;
        privateDefaultEngineIdHash = default_engine_hash;
        useSavedOrder = false;
      };
    };
  };
  bookmark = structure "bookmark" {
    name = field type.text { };
    address = field type.text { };
    location = field (type.enumeration [
      "menu"
      "toolbar"
    ]) { default = "menu"; };
    folders = list_field type.text;
  };
  indentation = depth: concatStringsSep "" (genList (_: "  ") depth);
  toolbar_folder = {
    name = "Bookmarks Toolbar";
    toolbar = true;
  };
  plain_folder = name: {
    inherit name;
    toolbar = false;
  };
  folder_path =
    entry:
    let
      toolbar_folders = optional (entry.location == "toolbar") toolbar_folder;
    in
    toolbar_folders ++ map plain_folder entry.folders;
  dates = ''ADD_DATE="1" LAST_MODIFIED="1"'';
  folder_heading =
    folder:
    if folder.toolbar then
      ''<H3 ${dates} PERSONAL_TOOLBAR_FOLDER="true">Bookmarks Toolbar</H3>''
    else
      "<H3 ${dates}>${escapeXML folder.name}</H3>";
  prefix_step =
    left: right: state: position:
    if state.equality && elemAt left position == elemAt right position then
      {
        equality = true;
        length = position + 1;
      }
    else
      state // { equality = false; };
  prefix_length =
    left: right:
    let
      start = {
        equality = true;
        length = 0;
      };
      common_length = min (length left) (length right);
      positions = genList id common_length;
    in
    (foldl' (prefix_step left right) start positions).length;
  closing_line = position: "${indentation (position + 1)}</DL><p>";
  closing_lines =
    path: depth:
    let
      position = offset: length path - 1 - offset;
      closed_positions = genList position (length path - depth);
    in
    map closing_line closed_positions;
  opening_pair =
    path: position:
    let
      line_indentation = indentation (position + 1);
    in
    [
      "${line_indentation}<DT>${folder_heading (elemAt path position)}"
      "${line_indentation}<DL><p>"
    ];
  opening_lines =
    path: depth:
    let
      position = offset: depth + offset;
      opened_positions = genList position (length path - depth);
    in
    concatMap (opening_pair path) opened_positions;
  bookmark_line =
    path: entry:
    let
      address = escapeXML entry.address;
      anchor = ''<A HREF="${address}" ${dates}>${escapeXML entry.name}</A>'';
    in
    "${indentation (length path + 1)}<DT>${anchor}";
  bookmark_step =
    state: entry:
    let
      path = folder_path entry;
      depth = prefix_length state.path path;
    in
    {
      lines =
        state.lines
        ++ closing_lines state.path depth
        ++ opening_lines path depth
        ++ [ (bookmark_line path entry) ];
      inherit path;
    };
  bookmark_lines =
    bookmarks:
    let
      start = {
        lines = [ ];
        path = [ ];
      };
      listing = foldl' bookmark_step start bookmarks;
    in
    listing.lines ++ closing_lines listing.path 0;
  bookmark_template = readFile ./foreign_code/bookmarks.html;
  bookmark_document =
    bookmarks:
    let
      listing = concatStringsSep "\n" (bookmark_lines bookmarks);
      document = replaceStrings [ "@bookmarks@" ] [ listing ] bookmark_template;
    in
    writeText "bookmarks.html" document;
  preference_line =
    profile_preferences: name:
    "user_pref(${toJSON name}, ${toJSON profile_preferences.${name}});\n";
  theme_modes = {
    dark_mode = 0;
    light_mode = 1;
  };
  release_directory = release: "${releases}/${release}/linux-x86_64/xpi";
  release_address =
    release: language: "${release_directory release}/${language}.xpi";
  profile_file = name: source: {
    path = "${profile_directory}/${name}";
    inherit source;
  };
in
adapter {
  port = browsers;
  name = "firefox";
  receivers = [ preferences ];
  settings = structure "firefox" {
    package = field type.derivation { default = firefox; };
    profile_name = field type.text { default = "default"; };
    language_packs = field (type.option (type.list type.text)) {
      default = null;
    };
    extensions = list_field type.derivation;
    native_messaging_hosts = field (type.list type.derivation) {
      default = [ gnome-browser-connector ];
    };
    bookmarks = list_field bookmark;
  };
  implementation =
    {
      node,
      settings,
      collection,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (settings)
        package
        bookmarks
        native_messaging_hosts
        ;
      inherit (dependencies) region;
      region_tag = if region == null then null else region.language.tag;
      region_language =
        if region_tag == null then null else head (split "-" region_tag);
      region_packs = optional (
        region_language != null && region_language != "en"
      ) region_language;
      language_packs = defaultTo region_packs settings.language_packs;
      language_preferences = optionalAttrs (region_tag != null) {
        "intl.locale.requested" = region_tag;
      };
      bookmark_file = bookmark_document bookmarks;
      bookmark_preferences = optionalAttrs (bookmarks != [ ]) {
        "browser.bookmarks.file" = "${bookmark_file}";
        "browser.places.importBookmarksHTML" = true;
      };
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      theme_preferences = optionalAttrs (theme != null) {
        "browser.theme.content-theme" = theme_modes.${theme.mode};
        "browser.theme.toolbar-theme" = theme_modes.${theme.mode};
      };
      profile_preferences =
        bookmark_preferences
        // theme_preferences
        // language_preferences
        // {
          "extensions.autoDisableScopes" = 0;
        };
      preference_names = attrNames profile_preferences;
      preference_lines = preference_line profile_preferences;
      preference_text = concatMapStrings preference_lines preference_names;
      preference_file = writeText "user.js" preference_text;
      release = head (split "-" package.version);
      language_pack = language: {
        name = "langpack-${language}@firefox.mozilla.org";
        value = {
          installation_mode = "normal_installed";
          install_url = release_address release language;
        };
      };
      language_pack_list = map language_pack language_packs;
      extension_settings = listToAttrs language_pack_list;
      extension_policies = optionalAttrs (extension_settings != { }) {
        ExtensionSettings = extension_settings;
      };
      policies = fixed_policies // extension_policies;
      package_arguments = wrapper_arguments: {
        extraPolicies = (wrapper_arguments.extraPolicies or { }) // policies;
        nativeMessagingHosts =
          (wrapper_arguments.nativeMessagingHosts or [ ]) ++ native_messaging_hosts;
      };
      browser_package = package.override package_arguments;
      profile_list = writeText "profiles.ini" (
        toINI { } {
          General = {
            StartWithLastProfile = 1;
            Version = 2;
          };
          Profile0 = {
            Default = 1;
            IsRelative = 1;
            Name = settings.profile_name;
            Path = profile_path;
          };
        }
      );
      extension_link = extension: {
        path = "${profile_directory}/extensions/${extension.addonId}.xpi";
        target = "${extension}/${addon_directory}/${extension.addonId}.xpi";
      };
      command = "firefox";
      variables = default_variables {
        placeholder = "browser";
        variable_name = "BROWSER";
        inherit collection entries command;
      };
      home = {
        programs = [ browser_package ];
        session = { inherit variables; };
        directories = [ { path = profile_directory; } ];
        files = [
          {
            path = "${configuration_directory}/profiles.ini";
            source = "${profile_list}";
          }
          (profile_file "user.js" "${preference_file}")
          (profile_file "search.json.mozlz4" "${search_file}")
          (profile_file "chrome/userContent.css" "${user_content}")
        ];
        links = map extension_link settings.extensions;
        persistence.directories = [ ".config/mozilla" ];
      };
    in
    {
      inherit (theme_concern) errors;
      interface.application = {
        inherit command;
        desktop_entry = "firefox.desktop";
        media_types = web_media_types;
      };
      contributions = [ (contribution preferences home) ];
    };
}
