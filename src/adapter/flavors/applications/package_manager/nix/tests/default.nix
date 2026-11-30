{ core, platform }:
let
  inherit (builtins) attrNames match readFile;
  inherit (core.module_system) contribution filling type;
  fixture = import ../../../../tests/fixture { inherit core platform; };
  adapter =
    platform.tree.nodes."flavors/applications/package_manager".adapters.nix;
  configuration_path = ".config/nix/nix.conf";
  manager_applications.package_manager.adapter = "nix";
  store_flavor = {
    package_store.adapter = "nix";
    services.message_bus.adapter = "dbus";
    security.authorization.adapter = "polkit";
  };
  manager_instance =
    arguments:
    fixture.instance (
      {
        key = "package_manager";
        applications = manager_applications;
        flavor = store_flavor;
      }
      // arguments
    );
  secret_preference.applications.package_manager.adapters.nix.included_files = [
    "/run/secrets/nix"
  ];
  default_manager = manager_instance { };
  secret_manager = manager_instance { alice = secret_preference; };
  secret_manager_bob = manager_instance {
    alice = secret_preference;
    user = "bob";
  };
  bare_manager = fixture.instance {
    key = "package_manager";
    applications = manager_applications;
  };
  configuration_source =
    manager: fixture.file_source configuration_path manager.contributions;
  secret_source = configuration_source secret_manager;
  bob_source = configuration_source secret_manager_bob;
  default_source = configuration_source default_manager;
  inclusion_presence =
    source: match "(.*\n)?!include /run/secrets/nix\n.*" (readFile source) != null;
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  dependency_key = name: adapter.dependencies.${name}.port.key;
  receiver_key = receiver: receiver.key;
  argument_text = argument: argument.text;
  step_summary = step: {
    inherit (step) name predecessors;
    arguments = map argument_text step.invocation.arguments;
  };
  activation_steps = contribution.values [
    "activation"
    "steps"
  ] default_manager.contributions;
  persistent_directories = contribution.values [
    "persistence"
    "directories"
  ] default_manager.contributions;
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
  manager_path = user: [
    "preferences"
    user
    "flavors"
    "console"
    "applications"
    "package_manager"
  ];
in
[
  {
    name = "nix includes no file by default";
    outcome = filled_settings.included_files;
    expectation = [ ];
  }
  {
    name = "a file to include is a text, never a number";
    outcome = settings_errors { included_files = [ 7 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "nix needs the store of packages of its flavor";
    outcome = map dependency_key (attrNames adapter.dependencies);
    expectation = [ "flavors.(flavor).package_store" ];
  }
  {
    name = "nix contributes the home of its user alone";
    outcome = map receiver_key adapter.receivers;
    expectation = [ "preferences.(user)" ];
  }
  {
    name = "a machine with nix as the package manager of its users assembles";
    outcome = map core.error.description default_manager.errors;
    expectation = [ ];
  }
  {
    name = "nix is the package manager of alice, started as nix";
    outcome = default_manager.interface;
    expectation = {
      command = "nix";
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "nix writes its configuration and the packages of its user";
    outcome = fixture.entry_paths "files" default_manager.contributions;
    expectation = [
      configuration_path
      ".config/nixpkgs"
    ];
  }
  {
    name = "the configuration of nix is a file of the store";
    outcome = match "/nix/store/[a-z0-9]+-nix.conf" default_source;
    expectation = [ ];
  }
  {
    name = "a file alice includes is included in her configuration alone";
    outcome = {
      alice = inclusion_presence secret_source;
      bob = inclusion_presence bob_source;
    };
    expectation = {
      alice = true;
      bob = false;
    };
  }
  {
    name = "nix removes the old profile of its user after the placement";
    outcome = map step_summary activation_steps;
    expectation = [
      {
        name = "nix_profile_cleanup";
        predecessors = [ ];
        arguments = [
          "--recursive"
          "--force"
          "/home/alice/.nix-defexpr"
          "/home/alice/.nix-profile"
        ];
      }
    ];
  }
  {
    name = "nix keeps the cache of its user across starts";
    outcome = persistent_directories;
    expectation = [ ".cache/nix" ];
  }
  {
    name = "a flavor without the store of packages refuses nix for every user";
    outcome = map error_summary bare_manager.errors;
    expectation = [
      {
        variant = "dependency_absence";
        path = manager_path "alice";
      }
      {
        variant = "dependency_absence";
        path = manager_path "bob";
      }
    ];
  }
]
