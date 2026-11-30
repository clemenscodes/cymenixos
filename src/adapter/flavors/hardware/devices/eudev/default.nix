{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages)
    callPackage
    coreutils
    eudev
    lib
    writeTextDir
    ;
  inherit (lib) unique;
  inherit (core.module_system) adapter contribution;
  inherit (core) error process;
  access_table = import ./access { inherit lib; };
  access_path = "lib/udev/rules.d/72-access.rules";
  rule_groups = [
    "audio"
    "cdrom"
    "clock"
    "dialout"
    "disk"
    "input"
    "kmem"
    "kvm"
    "lp"
    "render"
    "sgx"
    "tape"
    "tty"
    "video"
  ];
  groups = unique (rule_groups ++ access_table.groups);
  mechanism_error =
    kind_name:
    error.absence.mechanism {
      path = [ "access" ];
      resource_name = kind_name;
      inherit kind_name;
      action_name = "use";
    };
  administration_invocation =
    arguments: process.invocation "${eudev}/bin/udevadm" arguments;
  start_steps = [
    (process.step "device_daemon" (process.invocation "${eudev}/bin/udevd" [
      "--daemon"
    ]) { })
    (process.step "device_trigger" (administration_invocation [
      "trigger"
      "--action=add"
    ]) { predecessors = [ "device_daemon" ]; })
    (process.step "device_settlement" (administration_invocation [ "settle" ]) {
      predecessors = [ "device_trigger" ];
    })
  ];
  early_rules = "${eudev}/var/lib/udev/rules.d";
  early_steps = {
    devices = [
      (process.program_step "device_rule_directory" "${coreutils}/bin/mkdir"
        [
          "--parents"
          "/etc/udev"
        ]
        [ ]
      )
      (process.program_step "device_rules" "${coreutils}/bin/ln"
        [
          "--symbolic"
          "--no-target-directory"
          early_rules
          "/etc/udev/rules.d"
        ]
        [ "device_rule_directory" ]
      )
      (process.step "device_daemon"
        (process.invocation "${eudev}/bin/udevd" [
          "--daemon"
          "--resolve-names=never"
        ])
        {
          predecessors = [
            "device_rules"
            "devices"
            "processes"
            "system"
          ];
        }
      )
      (process.step "device_trigger"
        (administration_invocation [
          "trigger"
          "--action=add"
        ])
        {
          predecessors = [
            "device_daemon"
            "modules"
          ];
        }
      )
      (process.step "device_settlement" (administration_invocation [ "settle" ]) {
        predecessors = [ "device_trigger" ];
      })
    ];
    completion = [
      (process.step "device_daemon_exit" (administration_invocation [
        "control"
        "--exit"
      ]) { })
    ];
  };
in
adapter {
  port = ports.flavors.hardware.devices;
  name = "eudev";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  implementation =
    { contributions, ... }:
    let
      rule_files = contribution.values [ "rules" "files" ] contributions;
      rule_derivations = contribution.values [
        "rules"
        "derivations"
      ] contributions;
      accesses = contribution.values [ "access" ] contributions;
      access_outcome = access_table.outcome accesses;
      access_rules = writeTextDir access_path access_outcome.text;
      rules = callPackage ./rules {
        sources = {
          files = rule_files;
          derivations = rule_derivations ++ [ access_rules ];
        };
      };
    in
    {
      errors = map mechanism_error access_outcome.unknown_kind_names;
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          inherit groups;
          inherit (access_outcome) memberships;
          configuration_files = [
            {
              path = "/etc/udev/rules.d";
              source = "${rules}";
            }
          ];
        })
        (contribution ports.flavors.startup.init { inherit start_steps; })
        (contribution ports.flavors.startup.initramfs {
          steps = early_steps;
          contents = [ "${eudev}" ];
        })
      ];
    };
}
