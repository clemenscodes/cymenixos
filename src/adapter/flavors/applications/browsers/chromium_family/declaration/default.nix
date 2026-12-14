{ cymenixos }:
{ name, distribution }:
let
  inherit (cymenixos)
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
  inherit (ports.flavors.session) desktop;
  inherit (distribution) directories;
  default_variables = cymenixos.linux.applications.default_variables {
    inherit packages;
  };
  chromium_arguments =
    cymenixos.tree.families."flavors/applications/chromium_runtime".arguments;
  inherit (cymenixos.linux.applications) web_media_types;
  web_store_address = "https://clients2.google.com/service/update2/crx";
  features = structure "${name} features" {
    activations = field (type.list type.text) {
      default = distribution.features.activations;
    };
    deactivations = field (type.list type.text) {
      default = distribution.features.deactivations;
    };
  };
  extension_store = structure "${name} extension store" {
    address = field type.text { default = web_store_address; };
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
  extension_source =
    address:
    writeText "chromium-extension.json" (toJSON {
      external_update_url = address;
    });
  extension_directory = "${directories.configuration}/External Extensions";
  dictionary_directory = "${directories.configuration}/Dictionaries";
  extension_file = source: extension: {
    path = "${extension_directory}/${extension}.json";
    inherit source;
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "applications"
    "home"
  ];
  dependencies.desktop = type.option (type.adapter desktop);
  settings = structure name {
    package = field (type.option type.derivation) { default = null; };
    command_line = field command_line { default = { }; };
    extensions = list_field type.text;
    extension_store = field extension_store { default = { }; };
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
      inherit (settings.command_line.features) activations deactivations;
      browser_arguments = chromium_arguments {
        inherit (dependencies) desktop;
        arguments = arguments ++ theme_arguments;
        inherit activations deactivations;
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
      extension_text = extension_source settings.extension_store.address;
      extension_files = map (extension_file "${extension_text}") settings.extensions;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      stated_dictionary = region_dictionary region_concern.value;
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
      interface = {
        default_selection = default_presence;
        application = {
          inherit (distribution) command;
          media_types = web_media_types;
        };
        realization = {
          applications = {
            inherit (distribution) command desktop_entry window_class;
          };
          home = [ home ];
        };
      };
      errors =
        theme_concern.errors
        ++ region_concern.errors
        ++ argument_errors
        ++ wrapper_errors;
    };
}
