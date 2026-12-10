{ cymenixos }:
{ name, distribution }:
let
  inherit (cymenixos)
    contribution
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    any
    concatStringsSep
    filter
    match
    replaceStrings
    toJSON
    ;
  inherit (packages) hunspellDictsChromium lib writeText;
  inherit (lib)
    defaultTo
    hasPrefix
    optional
    ;
  inherit (structure) field list_field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) desktop;
  inherit (distribution) directories;
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  chromium_arguments = cymenixos.linux.applications.chromium_arguments {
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
  web_store_address = "https://clients2.google.com/service/update2/crx";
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
  features = structure "${name} features" {
    activations = list_field type.text;
    deactivations = list_field type.text;
  };
  command_line = structure "${name} command line" {
    arguments = list_field type.text;
    features = field features { default = { }; };
  };
  feature_switch_names = [
    "--enable-features"
    "--disable-features"
  ];
  feature_switch_presence =
    argument:
    let
      switch_prefix = switch_name: hasPrefix switch_name argument;
    in
    any switch_prefix feature_switch_names;
  argument_error =
    argument:
    error.mismatch.type {
      path = [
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
    path = [ "package" ];
    expectation = "a browser whose wrapper names no path of NixOS";
    finding = "a wrapper that probes /run/wrappers";
  };
  extension_source = writeText "chromium-extension.json" (toJSON {
    external_update_url = web_store_address;
  });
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
  region_dictionary =
    region:
    if region == null then
      null
    else
      hunspellDictsChromium.${replaceStrings [ "-" ] [ "_" ] region.language.tag}
        or null;
in
{
  receivers = [ preferences ];
  dependencies.desktop = type.option (type.adapter desktop);
  settings = structure name {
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
      entries,
      dependencies,
      ...
    }:
    let
      inherit (settings.command_line) arguments;
      package = defaultTo distribution.package settings.package;
      stated_features = settings.command_line.features;
      feature_union = kind: stated_features.${kind} ++ distribution.features.${kind};
      browser_arguments = chromium_arguments {
        inherit (dependencies) desktop;
        arguments = arguments ++ theme_arguments;
        activations = feature_union "activations";
        deactivations = feature_union "deactivations";
      };
      command_line_text = concatStringsSep " " browser_arguments;
      browser_package = distribution.browser_package package command_line_text;
      feature_arguments = filter feature_switch_presence arguments;
      argument_errors = map argument_error feature_arguments;
      wrapper_presence = wrapper_path_presence browser_package;
      wrapper_errors = optional wrapper_presence wrapper_error;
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
      dark_presence = theme != null && theme.mode == "dark_mode";
      theme_arguments = optional dark_presence "--force-dark-mode";
      extension_files = map extension_file settings.extensions;
      stated_dictionary = region_dictionary dependencies.region;
      region_dictionaries = optional (stated_dictionary != null) stated_dictionary;
      dictionaries = defaultTo region_dictionaries settings.dictionaries;
      dictionary_files = map dictionary_file dictionaries;
      default_presence = node.default_browser == entries.adapter;
      variables = default_variables {
        variable_name = "BROWSER";
        default = default_presence;
        inherit (distribution) command;
      };
      home = {
        programs = [ browser_package ];
        session = { inherit variables; };
        files = extension_files ++ dictionary_files;
        persistence.directories = directories.persistence;
      };
    in
    {
      interface.default = default_presence;
      interface.application = {
        inherit (distribution) command desktop_entry;
        media_types = web_media_types;
      };
      contributions = [ (contribution preferences home) ];
      errors = theme_concern.errors ++ argument_errors ++ wrapper_errors;
    };
}
