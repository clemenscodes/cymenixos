{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    error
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
    div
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
    hunspellDicts
    lib
    symlinkJoin
    writeText
    ;
  inherit (lib)
    concatMapStrings
    defaultTo
    escapeXML
    filterAttrs
    id
    mapAttrsToList
    mergeAttrsList
    min
    nameValuePair
    optional
    optionalAttrs
    ;
  inherit (lib.generators) toINI;
  inherit (structure) field list_field;
  inherit (cymenixos.process.structures) duration;
  inherit (ports.flavors.applications) browsers;
  inherit (ports.flavors.appearance) fonts;
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  inherit (cymenixos.linux.applications) web_media_types;
  configuration_directory = ".config/mozilla/firefox";
  profile_path = "default";
  profile_directory = "${configuration_directory}/${profile_path}";
  firefox_identifier = "{ec8030f7-c20a-464f-9b0e-13a3a9e97384}";
  addon_directory = "share/mozilla/extensions/${firefox_identifier}";
  releases = "https://releases.mozilla.org/pub/firefox/releases";
  option_boolean = field (type.option type.boolean) { default = null; };
  option_integer = field (type.option type.integer) { default = null; };
  activation_default = field type.boolean { default = true; };
  tracking_category_names = {
    cryptomining = "Cryptomining";
    email_tracking = "EmailTracking";
    fingerprinting = "Fingerprinting";
    suspected_fingerprinting = "SuspectedFingerprinting";
  };
  tracking_protection = structure "firefox tracking protection" {
    activation = option_boolean;
    categories = list_field (type.enumeration (attrNames tracking_category_names));
  };
  crash_reports = structure "firefox crash reports" {
    submission = option_boolean;
  };
  privacy = structure "firefox privacy" {
    telemetry = activation_default;
    studies = activation_default;
    form_history = activation_default;
    recommendations = option_boolean;
    encryption_requirement = option_boolean;
    crash_reports = field crash_reports { default = { }; };
    tracking_protection = field tracking_protection { default = { }; };
  };
  services = structure "firefox services" {
    accounts = activation_default;
    screenshots = activation_default;
    updates = activation_default;
    profile_import = activation_default;
  };
  notices = structure "firefox notices" {
    first_run = activation_default;
    post_update = activation_default;
    default_browser = activation_default;
    configuration_warning = option_boolean;
    translation = option_boolean;
  };
  passwords = structure "firefox passwords" {
    manager = option_boolean;
    primary_password = option_boolean;
    saving_offer = option_boolean;
    breach_alerts = option_boolean;
  };
  sponsored_section =
    name:
    structure "firefox ${name}" {
      activation = option_boolean;
      sponsorship = option_boolean;
    };
  home_page = structure "firefox home page" {
    search = option_boolean;
    highlights = option_boolean;
    weather = option_boolean;
    top_sites = field (sponsored_section "top sites") { default = { }; };
    stories = field (sponsored_section "stories") { default = { }; };
  };
  suggestions = structure "firefox address bar suggestions" {
    web = option_boolean;
    sponsorship = option_boolean;
    online_service = option_boolean;
    history = option_boolean;
    top_sites = option_boolean;
  };
  address_bar = structure "firefox address bar" {
    suggestions = field suggestions { default = { }; };
  };
  menu_bar = structure "firefox menu bar" {
    visibility = option_boolean;
    lock = field type.boolean { default = false; };
  };
  search_bar = structure "firefox search bar" {
    separation = option_boolean;
  };
  layout = structure "firefox layout" {
    menu_bar = field menu_bar { default = { }; };
    search_bar = field search_bar { default = { }; };
  };
  start_pages = {
    previous_session = "previous-session";
    home_page = "homepage";
    blank_page = "none";
  };
  startup = structure "firefox startup" {
    page = field (type.option (type.enumeration (attrNames start_pages))) {
      default = null;
    };
  };
  name_encryption = structure "firefox name resolution encryption" {
    activation = option_boolean;
    resolver = field (type.option type.text) { default = null; };
    fallback = option_boolean;
  };
  name_resolution = structure "firefox name resolution" {
    encryption = field name_encryption { default = { }; };
    prefetch = option_boolean;
    prediction = option_boolean;
  };
  tabs = structure "firefox tabs" {
    view = option_boolean;
  };
  negation = value: if value == null then null else !value;
  connection_limits = structure "firefox connection limits" {
    total = option_integer;
    server = option_integer;
    urgent_start = option_integer;
  };
  connections = structure "firefox connections" {
    limits = field connection_limits { default = { }; };
    pacing = option_boolean;
  };
  network = structure "firefox network" {
    prefetch = option_boolean;
    punycode = option_boolean;
    connections = field connections { default = { }; };
  };
  canvas_cache = structure "firefox canvas cache" {
    items = option_integer;
    size = option_integer;
  };
  font_cache = structure "firefox font cache" {
    size = option_integer;
  };
  caches = structure "firefox caches" {
    canvas = field canvas_cache { default = { }; };
    font = field font_cache { default = { }; };
  };
  accessibility = structure "firefox accessibility" {
    service = option_boolean;
  };
  style = structure "firefox style" {
    content = field (type.option type.text) { default = null; };
  };
  engine = structure "firefox search engine" {
    address = field (type.option type.text) { default = null; };
    parameters = field (type.map type.text) { default = { }; };
    aliases = list_field type.text;
    icon = field (type.option type.text) { default = null; };
    visibility = field type.boolean { default = true; };
    update_interval = field (type.option duration) { default = null; };
  };
  search = structure "firefox search" {
    default_engine = field (type.option type.text) { default = null; };
    engines = field (type.map engine) { default = { }; };
  };
  locked_preference = value: {
    Value = value;
    Status = "locked";
  };
  present_values = filterAttrs (_: value: value != null);
  absence_policy =
    name: activation: optionalAttrs (!activation) { ${name} = true; };
  value_policy = name: value: optionalAttrs (value != null) { ${name} = value; };
  section_policy =
    name: section:
    let
      values = present_values section;
    in
    optionalAttrs (values != { }) {
      ${name} = values // {
        Locked = true;
      };
    };
  tracking_policies =
    protection:
    let
      category_flag =
        category: nameValuePair tracking_category_names.${category} true;
      category_flags = listToAttrs (map category_flag protection.categories);
      tracking_policy = section_policy "EnableTrackingProtection" (
        { Value = protection.activation; } // category_flags
      );
    in
    optionalAttrs (protection.activation != null) tracking_policy;
  tracking_error = error.mismatch.type {
    path = [
      "privacy"
      "tracking_protection"
      "activation"
    ];
    expectation = "a stated activation beside the categories of tracking protection";
    finding = "null";
  };
  tracking_errors =
    protection:
    optional (
      protection.activation == null && protection.categories != [ ]
    ) tracking_error;
  privacy_policies =
    privacy_settings:
    mergeAttrsList [
      (absence_policy "DisableTelemetry" privacy_settings.telemetry)
      (absence_policy "DisableFirefoxStudies" privacy_settings.studies)
      (absence_policy "DisableFormHistory" privacy_settings.form_history)
      (tracking_policies privacy_settings.tracking_protection)
    ];
  service_policies =
    service_settings:
    mergeAttrsList [
      (absence_policy "DisableAccounts" service_settings.accounts)
      (absence_policy "DisableFirefoxScreenshots" service_settings.screenshots)
      (absence_policy "DisableAppUpdate" service_settings.updates)
      (absence_policy "DisableProfileImport" service_settings.profile_import)
    ];
  notice_policies =
    notice_settings:
    mergeAttrsList [
      (optionalAttrs (!notice_settings.first_run) { OverrideFirstRunPage = ""; })
      (optionalAttrs (!notice_settings.post_update) {
        OverridePostUpdatePage = "";
      })
      (absence_policy "DontCheckDefaultBrowser" notice_settings.default_browser)
    ];
  password_policies =
    password_settings:
    present_values {
      PasswordManagerEnabled = password_settings.manager;
      PrimaryPassword = password_settings.primary_password;
      OfferToSaveLoginsDefault = password_settings.saving_offer;
    };
  home_policies =
    home_settings:
    section_policy "FirefoxHome" {
      Search = home_settings.search;
      Highlights = home_settings.highlights;
      Weather = home_settings.weather;
      TopSites = home_settings.top_sites.activation;
      SponsoredTopSites = home_settings.top_sites.sponsorship;
      Stories = home_settings.stories.activation;
      SponsoredStories = home_settings.stories.sponsorship;
    };
  suggestion_policies =
    suggestion_settings:
    section_policy "FirefoxSuggest" {
      WebSuggestions = suggestion_settings.web;
      SponsoredSuggestions = suggestion_settings.sponsorship;
      OnlineEnabled = suggestion_settings.online_service;
    };
  startup_policies =
    page:
    optionalAttrs (page != null) {
      Homepage = {
        StartPage = start_pages.${page};
        Locked = true;
      };
    };
  name_policies =
    name_settings:
    let
      inherit (name_settings) encryption;
    in
    mergeAttrsList [
      (section_policy "DNSOverHTTPS" {
        Enabled = encryption.activation;
        ProviderURL = encryption.resolver;
        Fallback = encryption.fallback;
      })
      (value_policy "NetworkPrediction" name_settings.prediction)
    ];
  menu_bar_state =
    bar:
    if bar.visibility == null then
      null
    else if bar.lock then
      if bar.visibility then "always" else "never"
    else if bar.visibility then
      "default-on"
    else
      "default-off";
  search_bar_state =
    separation:
    if separation == null then
      null
    else if separation then
      "separate"
    else
      "unified";
  layout_policies =
    layout_settings:
    present_values {
      DisplayMenuBar = menu_bar_state layout_settings.menu_bar;
      SearchBar = search_bar_state layout_settings.search_bar.separation;
    };
  accessibility_value =
    service:
    if service == null then
      null
    else if service then
      -1
    else
      1;
  post_update_preferences =
    activation:
    optionalAttrs (!activation) {
      "browser.startup.homepage_override.mstone" = "ignore";
      "browser.startup.homepage_override.buildID" = "";
    };
  recommendation_preferences =
    recommendations:
    optionalAttrs (recommendations == false) {
      "extensions.recommendations.themeRecommendationUrl" = "";
    };
  policy_preferences =
    settings:
    let
      inherit (settings)
        privacy
        notices
        passwords
        caches
        network
        ;
      inherit (settings.address_bar) suggestions;
      inherit (network.connections) limits;
      stated_values = present_values {
        "accessibility.force_disabled" =
          accessibility_value settings.accessibility.service;
        "browser.aboutConfig.showWarning" = notices.configuration_warning;
        "browser.crashReports.unsubmittedCheck.autoSubmit2" =
          privacy.crash_reports.submission;
        "browser.translations.automaticallyPopup" = notices.translation;
        "browser.urlbar.suggest.history" = suggestions.history;
        "browser.urlbar.suggest.topsites" = suggestions.top_sites;
        "dom.security.https_only_mode" = privacy.encryption_requirement;
        "extensions.htmlaboutaddons.recommendations.enabled" = privacy.recommendations;
        "gfx.canvas.accelerated.cache-items" = caches.canvas.items;
        "gfx.canvas.accelerated.cache-size" = caches.canvas.size;
        "gfx.content.skia-font-cache-size" = caches.font.size;
        "network.IDN_show_punycode" = network.punycode;
        "network.http.max-connections" = limits.total;
        "network.http.max-persistent-connections-per-server" = limits.server;
        "network.http.max-urgent-start-excessive-connections-per-host" =
          limits.urgent_start;
        "network.http.pacing.requests.enabled" = network.connections.pacing;
        "network.prefetch-next" = network.prefetch;
        "network.predictor.enabled" = settings.name_resolution.prediction;
        "network.dns.disablePrefetch" = negation settings.name_resolution.prefetch;
        "network.dns.disablePrefetchFromHTTPS" =
          negation settings.name_resolution.prefetch;
        "browser.tabs.firefox-view" = settings.tabs.view;
        "browser.tabs.firefox-view-next" = settings.tabs.view;
        "signon.management.page.breach-alerts.enabled" = passwords.breach_alerts;
      };
    in
    stated_values
    // post_update_preferences notices.post_update
    // recommendation_preferences privacy.recommendations;
  preference_policies =
    settings:
    let
      stated_preferences = policy_preferences settings;
    in
    optionalAttrs (stated_preferences != { }) {
      Preferences = mapAttrs (_: locked_preference) stated_preferences;
    };
  setting_policies =
    settings:
    mergeAttrsList [
      (privacy_policies settings.privacy)
      (service_policies settings.services)
      (notice_policies settings.notices)
      (password_policies settings.passwords)
      (home_policies settings.home_page)
      (suggestion_policies settings.address_bar.suggestions)
      (startup_policies settings.startup.page)
      (name_policies settings.name_resolution)
      (layout_policies settings.layout)
      (preference_policies settings)
    ];
  engine_directory = "[cymenixos]/flavors.applications.browsers/firefox";
  engine_parameters = mapAttrsToList nameValuePair;
  engine_address = stated_engine: {
    template = stated_engine.address;
    params = engine_parameters stated_engine.parameters;
  };
  engine_icon = icon: optionalAttrs (icon != null) { _iconMapObj."16" = icon; };
  engine_interval =
    interval:
    optionalAttrs (interval != null) { _updateInterval = interval.milliseconds; };
  engine_visibility = visibility: optionalAttrs (!visibility) { hidden = true; };
  provided_alias =
    aliases: optionalAttrs (aliases != [ ]) { alias = head aliases; };
  custom_engine = name: stated_engine: {
    id = name;
    _name = name;
    _isAppProvided = false;
    _metaData = engine_visibility stated_engine.visibility;
    _loadPath = "${engine_directory}/${name}";
    _urls = [ (engine_address stated_engine) ];
    _definedAliases = stated_engine.aliases;
  };
  provided_engine = name: stated_engine: {
    id = name;
    _isAppProvided = true;
    _metaData =
      engine_visibility stated_engine.visibility
      // provided_alias stated_engine.aliases;
  };
  search_engine =
    name: stated_engine:
    let
      engine_entry =
        if stated_engine.address == null then
          provided_engine name stated_engine
        else
          custom_engine name stated_engine;
    in
    engine_entry
    // engine_icon stated_engine.icon
    // engine_interval stated_engine.update_interval;
  alias_error =
    name: stated_engine:
    error.mismatch.type {
      path = [
        "search"
        "engines"
        name
        "aliases"
      ];
      expectation = "at most one alias for an engine that Firefox brings";
      finding = concatStringsSep " " stated_engine.aliases;
    };
  alias_excess =
    stated_engine:
    stated_engine.address == null && length stated_engine.aliases > 1;
  alias_errors =
    engines:
    let
      excessive_engines = filterAttrs (_: alias_excess) engines;
    in
    mapAttrsToList alias_error excessive_engines;
  disclaimer = readFile ./foreign_code/search_disclaimer.txt;
  engine_hash =
    engine_name:
    convertHash {
      hash = hashString "sha256" "${profile_path}${engine_name}${disclaimer}";
      hashAlgo = "sha256";
      toHashFormat = "base64";
    };
  default_engine_metadata =
    engine_name:
    optionalAttrs (engine_name != null) {
      defaultEngineId = engine_name;
      defaultEngineIdHash = engine_hash engine_name;
      privateDefaultEngineId = engine_name;
      privateDefaultEngineIdHash = engine_hash engine_name;
    };
  search_document = search_settings: {
    version = 12;
    engines = mapAttrsToList search_engine search_settings.engines;
    metaData = default_engine_metadata search_settings.default_engine // {
      useSavedOrder = false;
    };
  };
  search_presence =
    search_settings:
    search_settings.default_engine != null || search_settings.engines != { };
  search_file =
    search_settings:
    callPackage ./search_configuration {
      configuration = toJSON (search_document search_settings);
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
  chrome_template = readFile ./foreign_code/userChrome.css;
  pixel_size = points: div (points * 8 + 3) 6;
  text_preferences =
    text:
    optionalAttrs (text != null) {
      "font.default.x-western" = "sans-serif";
      "font.name.sans-serif.x-western" = text.family;
      "font.size.variable.x-western" = pixel_size text.size;
    };
  monospace_preferences =
    monospace:
    optionalAttrs (monospace != null) {
      "font.name.monospace.x-western" = monospace.family;
      "font.size.monospace.x-western" = pixel_size monospace.size;
    };
  serif_preferences =
    serif:
    optionalAttrs (serif != null) {
      "font.name.serif.x-western" = serif.family;
    };
  region_dictionary =
    tag:
    if tag == null then
      null
    else
      hunspellDicts.${replaceStrings [ "-" ] [ "_" ] tag} or null;
  dictionary_preferences =
    dictionaries: tag:
    let
      dictionary_tree = symlinkJoin {
        name = "firefox-dictionaries";
        paths = dictionaries;
      };
      selection = optionalAttrs (tag != null) { "spellchecker.dictionary" = tag; };
    in
    optionalAttrs (dictionaries != [ ]) (
      {
        "spellchecker.dictionary_path" = "${dictionary_tree}/share/hunspell";
      }
      // selection
    );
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
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies.fonts = {
    text = type.option (type.adapter fonts.text);
    monospace = type.option (type.adapter fonts.monospace);
    serif = type.option (type.adapter fonts.serif);
  };
  settings = structure "firefox" {
    package = field type.derivation { default = firefox; };
    profile_name = field type.text { default = "default"; };
    language_packs = field (type.option (type.list type.text)) {
      default = null;
    };
    extensions = list_field type.derivation;
    native_messaging_hosts = list_field type.derivation;
    dictionaries = field (type.option (type.list type.derivation)) {
      default = null;
    };
    bookmarks = list_field bookmark;
    search = field search { default = { }; };
    startup = field startup { default = { }; };
    name_resolution = field name_resolution { default = { }; };
    privacy = field privacy { default = { }; };
    services = field services { default = { }; };
    notices = field notices { default = { }; };
    passwords = field passwords { default = { }; };
    home_page = field home_page { default = { }; };
    address_bar = field address_bar { default = { }; };
    layout = field layout { default = { }; };
    network = field network { default = { }; };
    caches = field caches { default = { }; };
    accessibility = field accessibility { default = { }; };
    style = field style { default = { }; };
    tabs = field tabs { default = { }; };
  };
  implementation =
    {
      node,
      settings,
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
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      region = region_concern.value;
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
      stated_dictionary = region_dictionary region_tag;
      region_dictionaries = optional (stated_dictionary != null) stated_dictionary;
      dictionaries = defaultTo region_dictionaries settings.dictionaries;
      spelling_preferences = dictionary_preferences dictionaries region_tag;
      font_concern =
        use:
        cymenixos.concern {
          port = fonts.${use};
          interface = dependencies.fonts.${use};
          exception = node.appearance.fonts.${use};
          path = [
            "appearance"
            "fonts"
            use
          ];
        };
      text_concern = font_concern "text";
      monospace_concern = font_concern "monospace";
      serif_concern = font_concern "serif";
      font_preferences =
        text_preferences text_concern.value
        // monospace_preferences monospace_concern.value
        // serif_preferences serif_concern.value;
      style_content = settings.style.content;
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
      chrome_presence = theme != null;
      chrome_text = cymenixos.appearance.palette_text theme.palette chrome_template;
      chrome_file = writeText "userChrome.css" chrome_text;
      chrome_files = optional chrome_presence (
        profile_file "chrome/userChrome.css" "${chrome_file}"
      );
      style_presence = style_content != null || chrome_presence;
      style_preferences = optionalAttrs style_presence {
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
      };
      profile_preferences =
        bookmark_preferences
        // theme_preferences
        // language_preferences
        // spelling_preferences
        // font_preferences
        // style_preferences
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
      policies = setting_policies settings // extension_policies;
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
      search_files = optional (search_presence settings.search) (
        profile_file "search.json.mozlz4" "${search_file settings.search}"
      );
      style_file = writeText "userContent.css" style_content;
      style_files = optional (style_content != null) (
        profile_file "chrome/userContent.css" "${style_file}"
      );
      command = "firefox";
      default_presence = node.default_browser == entries.adapter;
      variables = default_variables {
        variable_name = "BROWSER";
        default = default_presence;
        inherit command;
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
        ]
        ++ search_files
        ++ style_files
        ++ chrome_files;
        links = map extension_link settings.extensions;
        persistence.directories = [ ".config/mozilla" ];
      };
    in
    {
      errors =
        theme_concern.errors
        ++ text_concern.errors
        ++ monospace_concern.errors
        ++ serif_concern.errors
        ++ region_concern.errors
        ++ alias_errors settings.search.engines
        ++ tracking_errors settings.privacy.tracking_protection;
      interface = {
        default_selection = default_presence;
        application = {
          inherit command;
          media_types = web_media_types;
        };
        realization = {
          applications = {
            inherit command;
            desktop_entry = "firefox.desktop";
            window_class = "firefox";
          };
          home = [ home ];
        };
      };
    };
}
