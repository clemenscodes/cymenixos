{ cymenixos }:
let
  inherit (cymenixos) filling;
  inherit (builtins) head toJSON;
  inherit (cymenixos.packages) hunspellDictsChromium writeText;
  family =
    cymenixos.tree.families."flavors/applications/browsers/chromium_family".declaration;
  stub_package = package: command_line: {
    name = "stub-browser";
    inherit (package) buildCommand;
    inherit command_line;
  };
  distribution = buildCommand: {
    package = { inherit buildCommand; };
    browser_package = stub_package;
    features = {
      activations = [ "Stub" ];
      deactivations = [ ];
    };
    command = "stub";
    desktop_entry = "stub.desktop";
    window_class = "stub";
    directories = {
      configuration = ".config/stub";
      persistence = [ ".config/stub" ];
    };
  };
  stub = family {
    name = "stub";
    distribution = distribution "";
  };
  settings_outcome =
    stated_family: default_browser: stated_settings:
    stated_family.implementation {
      node = filling {
        type = cymenixos.ports.flavors.applications.browsers.settings;
        value = { inherit default_browser; };
      };
      settings = filling {
        type = stated_family.settings;
        value = {
          extensions = [ "extension" ];
          dictionaries = [ ];
        }
        // stated_settings;
      };
      entries.adapter = "stub";
      dependencies = {
        theme = null;
        region = null;
        desktop = null;
      };
    };
  outcome =
    stated_family: default_browser: arguments:
    settings_outcome stated_family default_browser {
      command_line = { inherit arguments; };
    };
  default_settings = filling {
    type = stub.settings;
    value = { };
  };
  store_address = "https://store.example.org/update";
  store_outcome = settings_outcome stub "stub" {
    extension_store.address = store_address;
  };
  extension_text =
    address:
    writeText "chromium-extension.json" (toJSON {
      external_update_url = address;
    });
  feature_outcome = settings_outcome stub "stub" {
    command_line.features.activations = [ ];
  };
  values =
    path: stated_outcome:
    cymenixos.linux.field_values path stated_outcome.interface.realization.home;
  default_outcome = outcome stub "stub" [ ];
  error_path = stated_error: stated_error.path;
  region_interface = tag: {
    language = {
      inherit tag;
      locale = "de_DE.UTF-8";
    };
  };
  regional_outcome =
    region: exception:
    stub.implementation {
      node = filling {
        type = cymenixos.ports.flavors.applications.browsers.settings;
        value = {
          default_browser = "stub";
          region = exception;
        };
      };
      settings = filling {
        type = stub.settings;
        value = { };
      };
      entries.adapter = "stub";
      dependencies = {
        theme = null;
        inherit region;
        desktop = null;
      };
    };
  dictionary_sources =
    exception:
    let
      stated_outcome = regional_outcome (region_interface "de-DE") exception;
    in
    map (file: file.source) (values [ "files" ] stated_outcome);
  wrapped = family {
    name = "stub";
    distribution = distribution "probe /run/wrappers/bin/sandbox";
  };
in
[
  {
    name = "the settings of a browser of the family are named after its adapter";
    outcome = stub.settings.name;
    expectation = "stub";
  }
  {
    name = "a browser of the family turns on the features of its distribution by default";
    outcome = (head (values [ "programs" ] default_outcome)).command_line;
    expectation = "--enable-features=Stub";
  }
  {
    name = "the default browser of the family states its command in BROWSER";
    outcome = values [
      "session"
      "variables"
    ] default_outcome;
    expectation = [
      {
        name = "BROWSER";
        value = "stub";
      }
    ];
  }
  {
    name = "a browser of the family that is not the default states no BROWSER";
    outcome = values [
      "session"
      "variables"
    ] (outcome stub "other" [ ]);
    expectation = [ ];
  }
  {
    name = "a browser of the family writes its extensions below its configuration";
    outcome = map (file: file.path) (values [ "files" ] default_outcome);
    expectation = [ ".config/stub/External Extensions/extension.json" ];
  }
  {
    name = "a browser of the family retains the directories of its distribution";
    outcome = values [
      "persistence"
      "directories"
    ] default_outcome;
    expectation = [ ".config/stub" ];
  }
  {
    name = "a browser of the family names the command and the entry of its own";
    outcome = {
      inherit (default_outcome.interface) default_selection;
      inherit (default_outcome.interface.application) command;
      inherit (default_outcome.interface.realization.applications)
        desktop_entry
        window_class
        ;
    };
    expectation = {
      default_selection = true;
      command = "stub";
      desktop_entry = "stub.desktop";
      window_class = "stub";
    };
  }
  {
    name = "an argument that names features is an error at the arguments of the adapter";
    outcome =
      map error_path
        (outcome stub "stub" [ "--enable-features=Translate" ]).errors;
    expectation = [
      [
        "command_line"
        "arguments"
      ]
    ];
  }
  {
    name = "a wrapper that probes a path of NixOS is an error at the package";
    outcome = map error_path (outcome wrapped "stub" [ ]).errors;
    expectation = [
      [ "package" ]
    ];
  }
  {
    name = "a browser of the family installs no extension and requests the Chrome Web Store";
    outcome = {
      inherit (default_settings) extensions;
      inherit (default_settings.extension_store) address;
    };
    expectation = {
      extensions = [ ];
      address = "https://clients2.google.com/service/update2/crx";
    };
  }
  {
    name = "a declared extension store reaches the file of every extension";
    outcome = map (file: file.source) (values [ "files" ] store_outcome);
    expectation = [ "${extension_text store_address}" ];
  }
  {
    name = "the features of the distribution are the default, and declared features replace them";
    outcome = {
      inherit (default_settings.command_line.features) activations deactivations;
      inherit (head (values [ "programs" ] feature_outcome)) command_line;
    };
    expectation = {
      activations = [ "Stub" ];
      deactivations = [ ];
      command_line = "";
    };
  }
  {
    name = "the language of the region selects the dictionary of a browser of the family";
    outcome = dictionary_sources { };
    expectation = [ "${hunspellDictsChromium.de_DE}" ];
  }
  {
    name = "an exception of the region replaces the language of the dictionary";
    outcome = dictionary_sources { language.tag = "fr-FR"; };
    expectation = [ "${hunspellDictsChromium.fr_FR}" ];
  }
  {
    name = "an absence of the region declines the dictionary of the region";
    outcome = dictionary_sources null;
    expectation = [ ];
  }
  {
    name = "an exception of the region without a region of the flavor is an error";
    outcome =
      map error_path
        (regional_outcome null { language.tag = "fr-FR"; }).errors;
    expectation = [ [ "region" ] ];
  }
]
