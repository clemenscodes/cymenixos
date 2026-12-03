{ cymenixos, ... }:
let
  inherit (packages)
    hyprland
    hyprlock
    lib
    runCommand
    writeTextFile
    xwayland
    ;
  inherit (lib) hiPrio optional;
  session_entry = hiPrio (writeTextFile {
    name = "hyprland-session";
    destination = "/share/wayland-sessions/hyprland.desktop";
    text = ''
      [Desktop Entry]
      Name=Hyprland
      Comment=An intelligent dynamic tiling Wayland compositor
      Exec=/usr/bin/start-hyprland --no-nixgl --path /usr/bin/Hyprland
      Type=Application
      DesktopNames=Hyprland
    '';
  });
  session_free_package =
    package:
    runCommand "${package.name}-without-sessions" { } ''
      cp --recursive --symbolic-link ${package} "$out"
      chmod --recursive u+w "$out/share"
      rm --recursive "$out/share/wayland-sessions"
    '';
  inherit (cymenixos)
    adapter
    capability_wrapper
    contribution
    packages
    ports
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
            session_entry
            (session_free_package package)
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
