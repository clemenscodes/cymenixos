{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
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
    error
    ports
    process
    type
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
  settlement_invocation =
    settlement: administration_invocation (settlement_arguments settlement);
  rule_file = name: text: writeText "${name}.rules" text;
  start_invocations = settlement: [
    (process.invocation "${eudev}/bin/udevd" [ "--daemon" ])
    (administration_invocation [
      "trigger"
      "--action=add"
      "--attr-nomatch=${device_mapper_attribute}"
    ])
    (administration_invocation [
      "trigger"
      "--action=change"
      "--attr-match=${device_mapper_attribute}"
    ])
    (settlement_invocation settlement)
  ];
  early_rules = "${eudev}/var/lib/udev/rules.d";
  early_phases = settlement: {
    devices = [
      (process.invocation "${coreutils}/bin/mkdir" [
        "--parents"
        "/etc/udev"
      ])
      (process.invocation "${coreutils}/bin/ln" [
        "--symbolic"
        "--no-target-directory"
        early_rules
        "/etc/udev/rules.d"
      ])
      (process.invocation "${eudev}/bin/udevd" [
        "--daemon"
        "--resolve-names=never"
      ])
      (administration_invocation [
        "trigger"
        "--action=add"
      ])
      (settlement_invocation settlement)
    ];
    completion = [
      (administration_invocation [
        "control"
        "--exit"
      ])
    ];
  };
in
adapter {
  port = ports.flavors.hardware.devices;
  name = "eudev";
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.devices = type.realizations "devices" channels.devices;
  realizations = [
    "root"
    "services"
    "early"
  ];
  required_realizations = [ "root" ];
  implementation =
    {
      node,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.devices;
      offered_files = field_values [ "rules" "files" ] receptions;
      machine_files = attrValues (mapAttrs rule_file node.rules);
      rule_files = unique (offered_files ++ machine_files);
      inherit (node) settlement;
      rule_derivations = unique (
        field_values [
          "rules"
          "derivations"
        ] receptions
      );
      accesses = field_values [ "access" ] receptions;
      device_kinds = field_values [ "kinds" ] receptions;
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
      interface.realization = {
        root = [
          {
            inherit groups;
            inherit (access_outcome) memberships;
            configuration_files = [
              {
                path = "/etc/udev/rules.d";
                source = "${rules}";
              }
            ];
          }
        ];
        services = [ { phases.start = start_invocations settlement; } ];
        early = [
          {
            phases = early_phases settlement;
            contents = [ "${eudev}" ];
          }
        ];
      };
    };
}
