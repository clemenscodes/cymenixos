{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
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
  catalog_node =
    testing_release:
    filling {
      type = node.port.settings;
      value.catalog.testing_release = testing_release;
    };
  outcome =
    testing_release: value:
    fwupd.implementation {
      node = catalog_node testing_release;
      settings = filling {
        type = fwupd.settings;
        inherit value;
      };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  received_value =
    testing_release: value: channel:
    head (outcome testing_release value).interface.realization.${channel};
  stable_value = received_value false { };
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
  root_work =
    testing_release: value:
    filling {
      type = cymenixos.linux.structures.generation.activation_work;
      value = received_value testing_release value "root";
    };
  configuration_summaries =
    testing_release: value:
    map file_summary (root_work testing_release value).configuration_files;
  testing_path = "/etc/fwupd/remotes.d/lvfs-testing.conf";
  testing_match = summary: summary.path == testing_path;
  testing_summary =
    testing_release:
    head (filter testing_match (configuration_summaries testing_release { }));
  updater_settings = {
    package = updater;
  };
  updater_value = received_value false updater_settings;
  updater_init = updater_value "services";
  updater_services = map service_summary updater_init.services;
  summary_package = summary: summary.package;
  updater_packages = map summary_package (
    configuration_summaries false updater_settings
  );
  provider_names = key: map package_name (stable_value key).providers;
  capsule_invocation = head (stable_value "root").phases.transition;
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
    name = "fwupd offers its realization in five channels of the interface linux";
    outcome = attrNames (outcome false { }).interface.realization;
    expectation = [
      "authorization"
      "bus"
      "root"
      "services"
      "tasks"
    ];
  }
  {
    name = "the init runs the daemon of fwupd as the service fwupd";
    outcome = map service_summary (stable_value "services").services;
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
        inherit (stable_value "tasks") tasks;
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
      message_bus = provider_names "bus";
      authorization = provider_names "authorization";
    };
    expectation = {
      message_bus = [ "fwupd" ];
      authorization = [ "fwupd" ];
    };
  }
  {
    name = "the root installs the programs of fwupd";
    outcome = map package_name (stable_value "root").programs;
    expectation = [ "fwupd" ];
  }
  {
    name = "the configuration, the remotes and the keys come from the package";
    outcome = configuration_summaries false { };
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
    name = "the stable releases retain the testing remote of the package";
    outcome = testing_summary false;
    expectation = {
      path = testing_path;
      mode = "0644";
      package = "fwupd";
      file = "/etc/fwupd/remotes.d/lvfs-testing.conf";
    };
  }
  {
    name = "the testing releases enable the testing remote of the adapter";
    outcome = testing_summary true;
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
    name = "the transition copies the installer of capsules to /run/fwupd-efi";
    outcome = {
      package = package_name capsule_invocation.program;
      file = package_file capsule_invocation.program;
      arguments = map argument_text capsule_invocation.arguments;
    };
    expectation = {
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
    name = "the root retains the state and the cache of fwupd";
    outcome = (stable_value "root").directories;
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
          dependencies = { };
          collection = { };
          entries = { };
          manifest = { };
          context = { };
        };
        scheduler = head result.interface.realization.tasks;
      in
      (head scheduler.tasks).time;
    expectation = {
      hour = 4;
      minute = 30;
      delay_bound.milliseconds = 0;
    };
  }
]
