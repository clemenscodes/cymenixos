{ cymenixos }:
let
  inherit (cymenixos) contribution filling;
  inherit (builtins) head;
  family = cymenixos.linux.applications.chromium_family { inherit cymenixos; };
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
    directories = {
      configuration = ".config/stub";
      persistence = [ ".config/stub" ];
    };
  };
  stub = family {
    name = "stub";
    distribution = distribution "";
  };
  outcome =
    stated_family: default_browser: arguments:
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
          command_line = { inherit arguments; };
        };
      };
      entries.adapter = "stub";
      dependencies = {
        theme = null;
        region = null;
        desktop = null;
      };
    };
  contribution_value = record: record.value;
  values =
    path: stated_outcome:
    contribution.values path (map contribution_value stated_outcome.contributions);
  default_outcome = outcome stub "stub" [ ];
  error_path = stated_error: stated_error.path;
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
    name = "a browser of the family joins the features of its distribution";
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
    name = "a browser of the family places its extensions below its configuration";
    outcome = map (file: file.path) (values [ "files" ] default_outcome);
    expectation = [ ".config/stub/External Extensions/extension.json" ];
  }
  {
    name = "a browser of the family keeps the directories of its distribution";
    outcome = values [
      "persistence"
      "directories"
    ] default_outcome;
    expectation = [ ".config/stub" ];
  }
  {
    name = "a browser of the family names the command and the entry of its own";
    outcome = {
      inherit (default_outcome.interface) default;
      inherit (default_outcome.interface.application) command desktop_entry;
    };
    expectation = {
      default = true;
      command = "stub";
      desktop_entry = "stub.desktop";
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
]
