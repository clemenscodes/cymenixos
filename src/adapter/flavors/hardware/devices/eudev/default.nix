{ cymenixos, ... }:
let
  inherit (cymenixos.packages)
    callPackage
    coreutils
    eudev
    lib
    writeText
    writeTextDir
    ;
  inherit (builtins) attrValues mapAttrs;
  inherit (lib) optional unique;
  inherit (cymenixos)
    adapter
    contribution
    error
    ports
    process
    ;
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
  device_mapper_attribute = "dm/name";
  settlement_arguments =
    settlement:
    let
      inherit (settlement) time_bound;
      seconds = time_bound.milliseconds / 1000;
    in
    [ "settle" ] ++ optional (time_bound != null) "--timeout=${toString seconds}";
  settlement_step =
    settlement: predecessor:
    process.step "device_settlement"
      (administration_invocation (settlement_arguments settlement))
      {
        predecessors = [ predecessor ];
      };
  rule_file = name: text: writeText "${name}.rules" text;
  start_steps = settlement: [
    (process.step "device_daemon" (process.invocation "${eudev}/bin/udevd" [
      "--daemon"
    ]) { })
    (process.step "device_trigger" (administration_invocation [
      "trigger"
      "--action=add"
      "--attr-nomatch=${device_mapper_attribute}"
    ]) { predecessors = [ "device_daemon" ]; })
    (process.step "device_mapper_trigger" (administration_invocation [
      "trigger"
      "--action=change"
      "--attr-match=${device_mapper_attribute}"
    ]) { predecessors = [ "device_trigger" ]; })
    (settlement_step settlement "device_mapper_trigger")
  ];
  early_rules = "${eudev}/var/lib/udev/rules.d";
  early_steps = settlement: {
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
      (settlement_step settlement "device_trigger")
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
    { node, contributions, ... }:
    let
      contributed_files = contribution.values [ "rules" "files" ] contributions;
      machine_files = attrValues (mapAttrs rule_file node.rules);
      rule_files = unique (contributed_files ++ machine_files);
      inherit (node) settlement;
      rule_derivations = unique (
        contribution.values [
          "rules"
          "derivations"
        ] contributions
      );
      accesses = contribution.values [ "access" ] contributions;
      device_kinds = contribution.values [ "kinds" ] contributions;
      access_outcome = access_table.outcome { inherit accesses device_kinds; };
      groups = unique (rule_groups ++ access_outcome.groups);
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
        (contribution ports.flavors.startup.init {
          start_steps = start_steps settlement;
        })
        (contribution ports.flavors.startup.initramfs {
          steps = early_steps settlement;
          contents = [ "${eudev}" ];
        })
      ];
    };
}
