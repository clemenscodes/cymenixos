{
  core,
  ports,
  packages,
  capability_wrapper,
  ...
}:
let
  inherit (packages)
    hyprland
    hyprlock
    lib
    xwayland
    ;
  inherit (lib) optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  lock_service = screen_lock: {
    name = screen_lock.meta.mainProgram;
    session = null;
  };
in
adapter {
  port = ports.flavors.display.sessions;
  name = "hyprland";
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.security.authentication.stack
  ];
  settings = structure "hyprland" {
    package = field type.derivation { default = hyprland; };
    screen_lock = field (type.option type.derivation) { default = hyprlock; };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package screen_lock;
      screen_locks = optional (screen_lock != null) screen_lock;
      wrapper = capability_wrapper {
        name = "Hyprland";
        program = "${package}/bin/Hyprland";
      };
      privileged_program = {
        path = "/usr/bin/Hyprland";
        source = "${wrapper}";
        mode = "0755";
        capabilities = "cap_sys_nice+ep";
      };
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [
            package
            xwayland
          ]
          ++ screen_locks;
          privileged_programs = [ privileged_program ];
        })
        (contribution ports.flavors.security.authentication.stack {
          services = map lock_service screen_locks;
        })
      ];
    };
}
