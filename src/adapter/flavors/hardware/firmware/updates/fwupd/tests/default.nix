{ cymenixos, ... }:
let
  inherit (builtins)
    derivation
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/firmware/updates";
  inherit (node.adapters) fwupd;
  updater = derivation {
    name = "updater-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  stage_node =
    stage:
    filling {
      type = node.port.settings;
      value.catalog = { inherit stage; };
    };
  outcome =
    stage: value:
    fwupd.implementation {
      node = stage_node stage;
      settings = filling {
        type = fwupd.settings;
        inherit value;
      };
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_match = key: contribution: contribution.receiver.key == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    stage: value: key:
    let
      inherit (outcome stage value) contributions;
      received = filter (receiver_match (port_key key)) contributions;
    in
    (head received).value;
  stable_value = received_value "stable_release" { };
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  argument_text = argument: argument.text;
  service_summary = service: {
    inherit (service) name;
    package = package_name service.invocation.program;
    file = package_file service.invocation.program;
    arguments = map argument_text service.invocation.arguments;
  };
  file_summary = file: {
    inherit (file) path mode;
    package = package_name file.source;
    file = package_file file.source;
  };
  hierarchy =
    stage: value:
    filling {
      type = cymenixos.linux.structures.generation.activation_work;
      value = received_value stage value "base.hierarchy";
    };
  configuration_summaries =
    stage: value: map file_summary (hierarchy stage value).configuration_files;
  testing_path = "/etc/fwupd/remotes.d/lvfs-testing.conf";
  testing_match = summary: summary.path == testing_path;
  testing_summary =
    stage: head (filter testing_match (configuration_summaries stage { }));
  updater_settings = {
    package = updater;
  };
  updater_value = received_value "stable_release" updater_settings;
  updater_init = updater_value "startup.init";
  updater_services = map service_summary updater_init.services;
  summary_package = summary: summary.package;
  updater_packages = map summary_package (
    configuration_summaries "stable_release" updater_settings
  );
  provider_names = key: map package_name (stable_value key).providers;
  capsule_step = head (stable_value "base.hierarchy").steps.transition;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = fwupd.settings;
        inherit value;
      }
    );
in
[
  {
    name = "fwupd contributes to five ports of the flavor";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome "stable_release" { }).contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).services.task_scheduler"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the init runs the daemon of fwupd as the service fwupd";
    outcome = map service_summary (stable_value "startup.init").services;
    expectation = [
      {
        name = "fwupd";
        package = "fwupd";
        file = "/libexec/fwupd/fwupd";
        arguments = [ ];
      }
    ];
  }
  {
    name = "the task scheduler refreshes the catalog every hour at a random minute";
    outcome =
      let
        inherit (stable_value "services.task_scheduler") tasks;
        task = head tasks;
      in
      {
        inherit (task) name time;
        package = package_name task.invocation.program;
        file = package_file task.invocation.program;
        arguments = map argument_text task.invocation.arguments;
      };
    expectation = {
      name = "firmware-catalog";
      time = {
        hour = null;
        minute = 0;
        delay_bound.milliseconds = 3600000;
      };
      package = "fwupd";
      file = "/bin/fwupdmgr";
      arguments = [ "refresh" ];
    };
  }
  {
    name = "the bus and the authorization receive the policy of fwupd";
    outcome = {
      message_bus = provider_names "services.message_bus";
      authorization = provider_names "security.authorization";
    };
    expectation = {
      message_bus = [ "fwupd" ];
      authorization = [ "fwupd" ];
    };
  }
  {
    name = "the hierarchy installs the programs of fwupd";
    outcome = map package_name (stable_value "base.hierarchy").programs;
    expectation = [ "fwupd" ];
  }
  {
    name = "the configuration, the remotes and the keys come from the package";
    outcome = configuration_summaries "stable_release" { };
    expectation = [
      {
        path = "/etc/fwupd/fwupd.conf";
        mode = "0640";
        package = "fwupd";
        file = "/etc/fwupd/fwupd.conf";
      }
      {
        path = "/etc/fwupd/remotes.d/lvfs.conf";
        mode = "0644";
        package = "fwupd";
        file = "/etc/fwupd/remotes.d/lvfs.conf";
      }
      {
        path = "/etc/fwupd/remotes.d/lvfs-embargo.conf";
        mode = "0644";
        package = "fwupd";
        file = "/etc/fwupd/remotes.d/lvfs-embargo.conf";
      }
      {
        path = "/etc/fwupd/remotes.d/vendor.conf";
        mode = "0644";
        package = "fwupd";
        file = "/etc/fwupd/remotes.d/vendor.conf";
      }
      {
        path = "/etc/fwupd/remotes.d/vendor-directory.conf";
        mode = "0644";
        package = "fwupd";
        file = "/etc/fwupd/remotes.d/vendor-directory.conf";
      }
      {
        path = "/etc/pki/fwupd";
        mode = "0644";
        package = "fwupd";
        file = "/etc/pki/fwupd";
      }
      {
        path = "/etc/pki/fwupd-metadata";
        mode = "0644";
        package = "fwupd";
        file = "/etc/pki/fwupd-metadata";
      }
      {
        path = "/etc/fwupd/remotes.d/lvfs-testing.conf";
        mode = "0644";
        package = "fwupd";
        file = "/etc/fwupd/remotes.d/lvfs-testing.conf";
      }
    ];
  }
  {
    name = "the stable releases keep the testing remote of the package";
    outcome = testing_summary "stable_release";
    expectation = {
      path = testing_path;
      mode = "0644";
      package = "fwupd";
      file = "/etc/fwupd/remotes.d/lvfs-testing.conf";
    };
  }
  {
    name = "the testing releases enable the testing remote of the adapter";
    outcome = testing_summary "testing_release";
    expectation = {
      path = testing_path;
      mode = "0644";
      package = "lvfs-testing.conf";
      file = "";
    };
  }
  {
    name = "a package that a configuration states replaces that of nixpkgs";
    outcome = {
      services = updater_services;
      configuration = updater_packages;
    };
    expectation = {
      services = [
        {
          name = "fwupd";
          package = "updater";
          file = "/libexec/fwupd/fwupd";
          arguments = [ ];
        }
      ];
      configuration = [
        "updater"
        "updater"
        "updater"
        "updater"
        "updater"
        "updater"
        "updater"
        "updater"
      ];
    };
  }
  {
    name = "the activation copies the installer of capsules to /run/fwupd-efi";
    outcome = {
      inherit (capsule_step) name predecessors;
      package = package_name capsule_step.invocation.program;
      file = package_file capsule_step.invocation.program;
      arguments = map argument_text capsule_step.invocation.arguments;
    };
    expectation = {
      name = "firmware_capsule_installer";
      predecessors = [ "activation" ];
      package = "coreutils";
      file = "/bin/cp";
      arguments = [
        "--recursive"
        "--no-target-directory"
        "--remove-destination"
        "${cymenixos.packages.fwupd-efi}/libexec/fwupd/efi"
        "/run/fwupd-efi"
      ];
    };
  }
  {
    name = "the hierarchy keeps the state and the cache of fwupd";
    outcome = (stable_value "base.hierarchy").directories;
    expectation = [
      { path = "/var/lib/fwupd"; }
      { path = "/var/cache/fwupd"; }
    ];
  }
  {
    name = "a package of fwupd that is a text is refused";
    outcome = setting_variants { package = "fwupd"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that fwupd does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a refresh of the catalog reaches the time of its task";
    outcome =
      let
        refresh = {
          hour = 4;
          minute = 30;
          delay_bound.milliseconds = 0;
        };
        result = fwupd.implementation {
          node = filling {
            type = node.port.settings;
            value.catalog = { inherit refresh; };
          };
          settings = filling {
            type = fwupd.settings;
            value = { };
          };
          contributions = [ ];
          dependencies = { };
          collection = { };
          entries = { };
          manifest = { };
          context = { };
        };
        scheduler = head (
          filter (receiver_match (port_key "services.task_scheduler")) result.contributions
        );
      in
      (head scheduler.value.tasks).time;
    expectation = {
      hour = 4;
      minute = 30;
      delay_bound.milliseconds = 0;
    };
  }
]
