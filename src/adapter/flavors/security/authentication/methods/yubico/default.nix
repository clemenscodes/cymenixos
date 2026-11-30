{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) yubico-pam;
  inherit (core.module_system) adapter contribution;
  inherit (core.security.structures.authentication.kinds.factor) yubico_otp;
  hierarchy_work = {
    programs = [ yubico-pam ];
  };
in
adapter {
  port = ports.flavors.security.authentication.methods;
  name = "yubico";
  receivers = [
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  settings = yubico_otp;
  implementation =
    {
      node,
      settings,
      ...
    }:
    {
      contributions = [
        (contribution ports.flavors.security.authentication.stack {
          factors = [
            {
              kind = "yubico_otp";
              kinds.yubico_otp = settings;
              inherit (node) services position;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy hierarchy_work)
      ];
    };
}
