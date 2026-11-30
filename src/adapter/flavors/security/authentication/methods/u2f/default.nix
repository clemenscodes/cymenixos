{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) libfido2 pam_u2f writeText;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  authentication_file = "/etc/u2f_keys";
  registration_structure = structure "u2f registration" {
    account = structure.field type.text { };
    mappings = structure.field (type.list type.text) { };
  };
  registration_line =
    registration:
    concatStringsSep ":" ([ registration.account ] ++ registration.mappings);
in
adapter {
  port = ports.flavors.security.authentication.methods;
  name = "u2f";
  receivers = [
    ports.flavors.security.authentication.stack
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
  ];
  settings = structure "u2f" {
    registrations = structure.field (type.list registration_structure) { };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      authentication_keys = writeText "u2f_keys" ''
        ${concatStringsSep "\n" (map registration_line settings.registrations)}
      '';
    in
    {
      contributions = [
        (contribution ports.flavors.security.authentication.stack {
          factors = [
            {
              kind = "u2f";
              kinds.u2f.key_file = authentication_file;
              inherit (node) services position;
            }
          ];
        })
        (contribution ports.flavors.hardware.devices {
          rules.files = [ "${libfido2}/etc/udev/rules.d/70-u2f.rules" ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ pam_u2f ];
          groups = [ "plugdev" ];
          configuration_files = [
            {
              path = authentication_file;
              source = "${authentication_keys}";
            }
          ];
        })
      ];
    };
}
