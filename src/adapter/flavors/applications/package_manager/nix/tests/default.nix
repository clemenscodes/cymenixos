{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    head
    match
    readFile
    ;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  adapter =
    cymenixos.tree.nodes."flavors/applications/package_manager".adapters.nix;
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
  flake_preference.applications.package_manager.adapters.nix.machine.flake =
    "/home/alice/machine";
  named_preference.applications.package_manager.adapters.nix.machine = {
    flake = "/home/alice/machine";
    name = "nani";
  };
  default_manager = manager_instance { };
  flake_manager = manager_instance { alice = flake_preference; };
  flake_manager_bob = manager_instance {
    alice = flake_preference;
    user = "bob";
  };
  named_manager = manager_instance { alice = named_preference; };
  secret_manager = manager_instance { alice = secret_preference; };
  secret_manager_bob = manager_instance {
    alice = secret_preference;
    user = "bob";
  };
  source_path = "/nix/store/0000000000000000000000000000000-source";
  source_preference.applications.package_manager.adapters.nix.machine = {
    flake = "/home/alice/.local/src/machine";
    source = source_path;
  };
  bare_source_preference.applications.package_manager.adapters.nix.machine.source =
    source_path;
  outside_preference.applications.package_manager.adapters.nix.machine.flake =
    "/srv/machine";
  source_manager = manager_instance { alice = source_preference; };
  source_manager_bob = manager_instance {
    alice = source_preference;
    user = "bob";
  };
  bare_source_manager = manager_instance { alice = bare_source_preference; };
  outside_manager = manager_instance { alice = outside_preference; };
  manager_steps =
    manager:
    contribution.values [
      "activation"
      "steps"
    ] manager.contributions;
  step_name = step: step.name;
  step_names = manager: map step_name (manager_steps manager);
  checkout_summary =
    manager:
    let
      checkout_presence = step: step.name == "machine_configuration_checkout";
      checkout_steps = filter checkout_presence (manager_steps manager);
    in
    map step_summary checkout_steps;
  manager_collections =
    manager: contribution.values [ "collections" ] manager.contributions;
  files_applications = manager_applications // {
    files = {
      manager.adapter = "yazi";
      directories.adapter = "xdg_user_dirs";
    };
  };
  files_manager =
    alice:
    fixture.instance {
      key = "files.manager";
      applications = files_applications;
      flavor = store_flavor;
      inherit alice;
    };
  source_files_manager = files_manager source_preference;
  plain_files_manager = files_manager { };
  shortcut_aliases = manager: (fixture.shell_work manager.contributions).aliases;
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
  program_text =
    manager: name:
    let
      programs = contribution.values [ "programs" ] manager.contributions;
      name_presence = program: program.name == name;
    in
    (head (filter name_presence programs)).text;
  text_presence = pattern: text: match ".*${pattern}.*" text != null;
  flake_text = program_text flake_manager;
  build_line = concatStringsSep " " [
    "nom build \"[$]flake#[$]attribute\""
    "--out-link \"[$]generation_link\" [\\]\n"
    "+--accept-flake-config \"[$]@\"\n"
  ];
  attribute_pattern = concatStringsSep "" [
    "attribute=\"machines[.]x86_64-linux[.]"
    "[$]host_name[.]generation\""
  ];
  host_name_pattern = "host_name=\"[$][(]cat /etc/hostname[)]\"";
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
    name = "nix names no flake of the machine by default";
    outcome = filled_settings.machine;
    expectation = {
      flake = null;
      name = null;
      source = null;
    };
  }
  {
    name = "the flake of the machine is a text, never a number";
    outcome = settings_errors { machine.flake = 7; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a person without the flake of the machine has no commands and no variable";
    outcome = {
      programs = fixture.program_names default_manager.contributions;
      variables = fixture.session_variables default_manager.contributions;
    };
    expectation = {
      programs = [ ];
      variables = [ ];
    };
  }
  {
    name = "the flake of alice gives her the commands and the variable FLAKE, never bob";
    outcome = {
      alice = fixture.program_names flake_manager.contributions;
      bob = fixture.program_names flake_manager_bob.contributions;
      variables = fixture.session_variables flake_manager.contributions;
    };
    expectation = {
      alice = [
        "sw"
        "sw-user"
        "sw-boot"
      ];
      bob = [ ];
      variables = [
        {
          name = "FLAKE";
          separator = null;
          value = "/home/alice/machine";
        }
      ];
    };
  }
  {
    name = "sw builds the generation of the machine of the host name from the flake";
    outcome = {
      flake = text_presence "\nflake=/home/alice/machine\n" (flake_text "sw");
      host_name = text_presence host_name_pattern (flake_text "sw");
      attribute = text_presence attribute_pattern (flake_text "sw");
      build = text_presence build_line (flake_text "sw");
    };
    expectation = {
      flake = true;
      host_name = true;
      attribute = true;
      build = true;
    };
  }
  {
    name = "the name of the machine in the settings replaces the host name";
    outcome = {
      name = text_presence "\nhost_name=nani\n" (program_text named_manager "sw");
      host_name_file = text_presence "/etc/hostname" (
        program_text named_manager "sw"
      );
    };
    expectation = {
      name = true;
      host_name_file = false;
    };
  }
  {
    name = "sw compares the running machine generation with the new one through nvd";
    outcome = text_presence (concatStringsSep "" [
      "running_link=\"/run/cymenixos/generation\".*"
      "nvd diff \"[$]running_generation\" \"[$]machine_generation\""
    ]) (flake_text "sw");
    expectation = true;
  }
  {
    name = "sw and sw-user switch, sw-boot boots the new generation";
    outcome = {
      sw = text_presence "sudo cymenixos switch \"[$]machine_generation\"" (
        flake_text "sw"
      );
      sw_user = text_presence "sudo cymenixos switch \"[$]machine_generation\"" (
        flake_text "sw-user"
      );
      sw_boot = text_presence "sudo cymenixos boot \"[$]machine_generation\"" (
        flake_text "sw-boot"
      );
    };
    expectation = {
      sw = true;
      sw_user = true;
      sw_boot = true;
    };
  }
  {
    name = "a switch that needs a reboot sends the person to sw-boot";
    outcome = text_presence (concatStringsSep "" [
      "status. = 3 .; then.*"
      "sw: reboot required, run sw-boot"
    ]) (flake_text "sw");
    expectation = true;
  }
  {
    name = "sw builds into a temporary directory that it removes, never into a link result";
    outcome = {
      removal = text_presence "trap 'rm --recursive --force \"[$]directory\"' EXIT" (
        flake_text "sw"
      );
      result = text_presence "result" (flake_text "sw");
    };
    expectation = {
      removal = true;
      result = false;
    };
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
    name = "nix contributes the home, the shell and the directories of its user";
    outcome = map receiver_key adapter.receivers;
    expectation = [
      "preferences.(user)"
      "flavors.(flavor).session.shell"
      "flavors.(flavor).applications.files.directories"
    ];
  }
  {
    name = "nix gives the shell an alias that evaluates the flake of the directory";
    outcome = (fixture.shell_work default_manager.contributions).aliases;
    expectation."nix-repl-flake" =
      "nix repl --expr \"builtins.getFlake \\\"$PWD\\\"\"";
  }
  {
    name = "a machine with nix as the package manager of its users assembles";
    outcome = map cymenixos.error.description default_manager.errors;
    expectation = [ ];
  }
  {
    name = "nix is the package manager of alice, started as nix";
    outcome = default_manager.interface;
    expectation.application = {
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
  {
    name = "nix names no source of the configuration of the machine by default";
    outcome = filled_settings.machine.source;
    expectation = null;
  }
  {
    name = "the source of the configuration of the machine is a text, never a number";
    outcome = settings_errors { machine.source = 7; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the flake and its source of alice copy the source to the flake, never for bob";
    outcome = {
      alice = checkout_summary source_manager;
      bob = checkout_summary source_manager_bob;
    };
    expectation = {
      alice = [
        {
          name = "machine_configuration_checkout";
          predecessors = [ ];
          arguments = [
            "/home/alice/.local/src/machine"
            source_path
          ];
        }
      ];
      bob = [ ];
    };
  }
  {
    name = "a flake without its source or a source without its flake copies nothing";
    outcome = {
      flake = step_names flake_manager;
      source = step_names bare_source_manager;
    };
    expectation = {
      flake = [ "nix_profile_cleanup" ];
      source = [ "nix_profile_cleanup" ];
    };
  }
  {
    name = "the flake of alice in her home is the directory of the configuration of her machine";
    outcome = {
      alice = manager_collections source_manager;
      bob = manager_collections source_manager_bob;
    };
    expectation = {
      alice = [
        {
          name = "machine_configuration";
          path = ".local/src/machine";
        }
      ];
      bob = [ ];
    };
  }
  {
    name = "a flake outside the home is no directory of the person";
    outcome = manager_collections outside_manager;
    expectation = [ ];
  }
  {
    name = "the shortcut ne opens the flake of alice in her manager of files";
    outcome = {
      errors = map cymenixos.error.description source_files_manager.errors;
      ne = (shortcut_aliases source_files_manager).ne or null;
    };
    expectation = {
      errors = [ ];
      ne = "y \"$HOME/.local/src/machine\"";
    };
  }
  {
    name = "a person without the flake has no shortcut ne and no error";
    outcome = {
      errors = map cymenixos.error.description plain_files_manager.errors;
      ne = (shortcut_aliases plain_files_manager).ne or null;
    };
    expectation = {
      errors = [ ];
      ne = null;
    };
  }
]
