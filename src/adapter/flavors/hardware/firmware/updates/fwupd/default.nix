{ cymenixos, ... }:
let
  inherit (cymenixos.packages) coreutils fwupd-efi;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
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
  capsule_invocation = process.invocation "${coreutils}/bin/cp" capsule_installer_arguments;
in
adapter {
  port = ports.flavors.hardware.firmware.updates;
  name = "fwupd";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "bus"
    "authorization"
    "tasks"
    "root"
  ];
  required_realizations = [
    "bus"
    "authorization"
    "root"
  ];
  settings = structure "fwupd" {
    package = field type.derivation { default = cymenixos.packages.fwupd; };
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
      testing_configuration = {
        path = "/etc/${testing_remote_file}";
        source =
          if node.catalog.testing_release then
            testing_remote
          else
            "${fwupd}/etc/${testing_remote_file}";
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
        time = node.catalog.refresh;
      };
    in
    {
      interface.realization = {
        services = [ { services = [ daemon_service ]; } ];
        bus = [ { providers = [ fwupd ]; } ];
        authorization = [ { providers = [ fwupd ]; } ];
        tasks = [ { tasks = [ refresh_task ]; } ];
        root = [
          {
            programs = [ fwupd ];
            inherit configuration_files;
            directories = state_directories;
            phases.transition = [ capsule_invocation ];
          }
        ];
      };
    };
}
