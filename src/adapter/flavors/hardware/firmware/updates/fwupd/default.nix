{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) coreutils fwupd-efi;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  daemon_configuration_file = "fwupd/fwupd.conf";
  remote_file = name: "fwupd/remotes.d/${name}.conf";
  testing_remote_file = remote_file "lvfs-testing";
  package_remote_names = [
    "lvfs"
    "lvfs-embargo"
    "vendor"
    "vendor-directory"
  ];
  package_remote_files = map remote_file package_remote_names;
  package_files = package_remote_files ++ [
    "pki/fwupd"
    "pki/fwupd-metadata"
  ];
  testing_remote = "${./foreign_code/lvfs-testing.conf}";
  state_directories = [
    { path = "/var/lib/fwupd"; }
    { path = "/var/cache/fwupd"; }
  ];
  capsule_installer_arguments = [
    "--recursive"
    "--no-target-directory"
    "--remove-destination"
    "${fwupd-efi}/libexec/fwupd/efi"
    "/run/fwupd-efi"
  ];
  capsule_installer_step =
    process.program_step "firmware_capsule_installer" "${coreutils}/bin/cp"
      capsule_installer_arguments
      [ "activation" ];
in
adapter {
  port = ports.flavors.hardware.firmware.updates;
  name = "fwupd";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.security.authorization
    ports.flavors.services.task_scheduler
    ports.flavors.base.hierarchy
  ];
  settings = structure "fwupd" {
    package = field type.derivation { default = packages.fwupd; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      fwupd = settings.package;
      configuration_file = file: {
        path = "/etc/${file}";
        source = "${fwupd}/etc/${file}";
      };
      daemon_configuration = configuration_file daemon_configuration_file // {
        mode = "0640";
      };
      testing_sources = {
        stable_release = "${fwupd}/etc/${testing_remote_file}";
        testing_release = testing_remote;
      };
      testing_configuration = {
        path = "/etc/${testing_remote_file}";
        source = testing_sources.${node.catalog.stage};
      };
      package_configuration = map configuration_file package_files;
      configuration_files = [
        daemon_configuration
      ]
      ++ package_configuration
      ++ [ testing_configuration ];
      daemon_invocation = process.invocation "${fwupd}/libexec/fwupd/fwupd" [ ];
      daemon_service = {
        name = "fwupd";
        log.name = "fwupd";
        invocation = daemon_invocation;
      };
      refresh_invocation = process.invocation "${fwupd}/bin/fwupdmgr" [
        "refresh"
      ];
      refresh_task = {
        name = "firmware-catalog";
        invocation = refresh_invocation;
        time = {
          minute = 0;
          delay_bound_seconds = 3600;
        };
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ daemon_service ];
        })
        (contribution ports.flavors.services.message_bus {
          providers = [ fwupd ];
        })
        (contribution ports.flavors.security.authorization {
          providers = [ fwupd ];
        })
        (contribution ports.flavors.services.task_scheduler {
          tasks = [ refresh_task ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ fwupd ];
          inherit configuration_files;
          directories = state_directories;
          steps.transition = [ capsule_installer_step ];
        })
      ];
    };
}
