{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    any
    attrNames
    attrValues
    concatMap
    concatStringsSep
    filter
    match
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    callPackage
    chromium
    hunspellDictsChromium
    lib
    writeText
    ;
  inherit (lib)
    defaultTo
    hasPrefix
    optional
    unique
    ;
  inherit (core.module_system)
    adapter
    contribution
    error
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications) browsers;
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
  web_store_address = "https://clients2.google.com/service/update2/crx";
  brave = callPackage ./brave { };
  sandbox_probe = readFile ./foreign_code/sandbox_probe.sh;
  store_sandbox = readFile ./foreign_code/store_sandbox.sh;
  sandbox_command =
    wrapper_attributes:
    replaceStrings [ sandbox_probe ] [ store_sandbox ]
      wrapper_attributes.buildCommand;
  sandbox_attributes = wrapper_attributes: {
    buildCommand = sandbox_command wrapper_attributes;
  };
  chromium_package =
    package: command_line:
    let
      command_line_package = package.override {
        commandLineArgs = command_line;
      };
    in
    command_line_package.overrideAttrs sandbox_attributes;
  brave_package =
    package: command_line: package.override { inherit command_line; };
  feature_absence = {
    activations = [ ];
    deactivations = [ ];
  };
  distributions = {
    chromium = {
      package = chromium;
      browser_package = chromium_package;
      features = feature_absence;
      command = "chromium";
      desktop_entry = "chromium-browser.desktop";
      directories = {
        configuration = ".config/chromium";
        persistence = [
          ".cache/chromium"
          ".config/chromium"
        ];
      };
    };
    brave = {
      package = brave;
      browser_package = brave_package;
      inherit (brave) features;
      command = "brave";
      desktop_entry = "brave-browser.desktop";
      directories = {
        configuration = ".config/BraveSoftware/Brave-Browser";
        persistence = [
          ".cache/BraveSoftware"
          ".config/BraveSoftware"
        ];
      };
    };
  };
  default_extensions = [
    "cjpalhdlnbpafiamejdnhcphjbkeiagm"
    "nngceckbapebfimnlniiiahkandclblb"
    "lnjaiaapbakfhlbjenjkhffcdpoompki"
    "hlepfoohegkhhmjieoechaddaejaokhf"
    "kmhcihpebfmpgmihbkipmjlmmioameka"
    "dbepggeogbaibhgnhhndojpepiihcmeb"
    "khncfooichmfjbepaaaebmommgaepoid"
    "gebbhagfogifgggkldgodflihgfeippi"
    "ienfalfjdbdpebioblfackkekamfmbnh"
  ];
  features = structure "chromium features" {
    activations = field (type.list type.text) {
      default = [ "UseOzonePlatform" ];
    };
    deactivations = list_field type.text;
  };
  command_line = structure "chromium command line" {
    arguments = field (type.list type.text) {
      default = [ "--ozone-platform=wayland" ];
    };
    features = field features { default = { }; };
  };
  switches = {
    activations = "--enable-features";
    deactivations = "--disable-features";
  };
  feature_switch_names = attrValues switches;
  feature_switch_presence =
    argument:
    let
      switch_prefix = switch_name: hasPrefix switch_name argument;
    in
    any switch_prefix feature_switch_names;
  settings_path =
    name:
    [
      "adapters"
      "chromium"
    ]
    ++ name;
  argument_error =
    argument:
    error.mismatch.type {
      path = settings_path [
        "command_line"
        "arguments"
      ];
      expectation = "an argument that names no features, which features states";
      finding = argument;
    };
  wrapper_path_presence =
    package:
    let
      build_command = package.buildCommand or "";
    in
    match ".*/run/wrappers/.*" build_command != null;
  wrapper_error = error.mismatch.type {
    path = settings_path [ "package" ];
    expectation = "a browser whose wrapper names no path of NixOS";
    finding = "a wrapper that probes /run/wrappers";
  };
  feature_switch =
    switch_name: feature_names:
    optional (
      feature_names != [ ]
    ) "${switch_name}=${concatStringsSep "," feature_names}";
  extension_source = writeText "chromium-extension.json" (toJSON {
    external_update_url = web_store_address;
  });
in
adapter {
  port = browsers;
  name = "chromium";
  receivers = [ preferences ];
  settings = structure "chromium" {
    distribution = field (type.enumeration [
      "chromium"
      "brave"
    ]) { default = "chromium"; };
    package = field (type.option type.derivation) { default = null; };
    command_line = field command_line { default = { }; };
    extensions = field (type.list type.text) { default = default_extensions; };
    dictionaries = field (type.option (type.list type.derivation)) {
      default = null;
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings.command_line) arguments;
      distribution = distributions.${settings.distribution};
      inherit (distribution) directories;
      package = defaultTo distribution.package settings.package;
      stated_features = settings.command_line.features;
      feature_union =
        kind: unique (stated_features.${kind} ++ distribution.features.${kind});
      kind_switch = kind: feature_switch switches.${kind} (feature_union kind);
      feature_switches = concatMap kind_switch (attrNames switches);
      command_line_text = concatStringsSep " " (
        arguments ++ theme_arguments ++ feature_switches
      );
      browser_package = distribution.browser_package package command_line_text;
      feature_arguments = filter feature_switch_presence arguments;
      argument_errors = map argument_error feature_arguments;
      wrapper_presence = wrapper_path_presence browser_package;
      wrapper_errors = optional wrapper_presence wrapper_error;
      extension_directory = "${directories.configuration}/External Extensions";
      dictionary_directory = "${directories.configuration}/Dictionaries";
      extension_file = extension: {
        path = "${extension_directory}/${extension}.json";
        source = "${extension_source}";
      };
      dictionary_file = dictionary: {
        path = "${dictionary_directory}/${dictionary.passthru.dictFileName}";
        source = "${dictionary}";
      };
      theme = core.concern.binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      dark_presence = theme != null && theme.mode == "dark_mode";
      theme_arguments = optional dark_presence "--force-dark-mode";
      inherit (settings) extensions;
      extension_files = map extension_file extensions;
      inherit (dependencies) region;
      region_dictionary =
        if region == null then
          null
        else
          hunspellDictsChromium.${replaceStrings [ "-" ] [ "_" ] region.language.tag}
            or null;
      region_dictionaries = optional (region_dictionary != null) region_dictionary;
      dictionaries = defaultTo region_dictionaries settings.dictionaries;
      dictionary_files = map dictionary_file dictionaries;
      home = {
        programs = [ browser_package ];
        files = extension_files ++ dictionary_files;
        persistence.directories = directories.persistence;
      };
    in
    {
      interface = {
        inherit (distribution) command desktop_entry;
        media_types = web_media_types;
      };
      contributions = [ (contribution preferences home) ];
      errors = theme_errors ++ argument_errors ++ wrapper_errors;
    };
}
