{ cymenixos, ... }:
let
  inherit (builtins)
    fromJSON
    readFile
    replaceStrings
    toJSON
    ;
  inherit (cymenixos.packages) util-linux writeText;
  inherit (cymenixos)
    adapter
    contribution
    permission
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  service_account = "xremap";
  input_device_creation_need = permission.need {
    principal = permission.principal.service_identity service_account;
    resource = permission.resources.input_device_creation;
    actions = [ "create" ];
    mechanisms = [
      "group"
      "device_rule"
    ];
  };
  input_need = permission.need {
    principal = permission.principal.service_identity service_account;
    resource = permission.resources.input_devices;
    actions = [ "read" ];
    mechanisms = [
      "group"
      "device_rule"
    ];
  };
  service_arguments = package: [
    "--reuid=${service_account}"
    "--regid=${service_account}"
    "--init-groups"
    "--inh-caps=-all"
    "--bounding-set=-all"
    "--no-new-privs"
    "--"
    "${package}/bin/xremap"
    "--watch"
    "/etc/xremap/config.yml"
  ];
  rule_template = readFile ./foreign_code/modifier_map.json;
  placeholders = [
    "\"@name@\""
    "\"@key@\""
    "\"@modifier_key@\""
    "\"@tap_key@\""
    "\"@tap_timeout_milliseconds@\""
  ];
  modifier_rule =
    modifier_map:
    let
      inherit (modifier_map) modifier tap;
      values = [
        (toJSON modifier_map.name)
        (toJSON modifier_map.key)
        (toJSON modifier.key)
        (toJSON tap.key)
        (toString tap.timeout_milliseconds)
      ];
    in
    fromJSON (replaceStrings placeholders values rule_template);
in
adapter {
  port = ports.flavors.hardware.peripherals.input.remapping;
  name = "xremap";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authorization
    ports.flavors.hardware.devices
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  settings = structure "xremap" {
    package = field type.derivation { default = cymenixos.packages.xremap; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (settings) package;
      modmap = map modifier_rule node.modifier_maps;
      configuration = writeText "xremap.yml" (toJSON {
        inherit modmap;
      });
      service = {
        name = "xremap";
        log.name = "xremap";
        invocation = process.invocation "${util-linux}/bin/setpriv" (
          service_arguments package
        );
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init { services = [ service ]; })
        (contribution ports.flavors.security.authorization {
          needs = [
            input_need
            input_device_creation_need
          ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.files = [ "${./foreign_code/uinput.rules}" ];
        })
        (contribution ports.flavors.startup.initramfs {
          modules.start = [ "uinput" ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ package ];
          groups = [
            "uinput"
            "input"
          ];
          service_accounts = [
            {
              name = service_account;
              groups = [
                "input"
                "uinput"
              ];
            }
          ];
          configuration_files = [
            {
              path = "/etc/xremap/config.yml";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}
