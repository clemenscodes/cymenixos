{ cymenixos, ... }:
let
  inherit (packages)
    callPackage
    hyprland
    lib
    writeTextFile
    xdg-desktop-portal-hyprland
    xwayland
    ;
  inherit (lib) hiPrio optional;
  desktop_entry = "hyprland.desktop";
  default_command = "/usr/bin/start-hyprland --no-nixgl --path /usr/bin/Hyprland";
  session_entry =
    start:
    hiPrio (writeTextFile {
      name = "hyprland-session";
      destination = "/share/wayland-sessions/${desktop_entry}";
      text = ''
        [Desktop Entry]
        Name=Hyprland
        Comment=An intelligent dynamic tiling Wayland compositor
        Exec=${start.command}
        Type=Application
        DesktopNames=Hyprland
      '';
    });
  session_free_package =
    package: callPackage ./session_free_package { inherit package; };
  inherit (cymenixos)
    adapter
    capability_wrapper
    packages
    ports
    structure
    type
    ;
  inherit (structure) field;
  socket_paths = [
    "/tmp/.X11-unix"
    "/tmp/.ICE-unix"
  ];
  socket_directory = path: {
    inherit path;
    mode = "1777";
  };
  portal_backend = package: {
    inherit package;
    name = "hyprland";
    desktop = "hyprland";
    interfaces = [ ];
  };
in
adapter {
  port = ports.flavors.display.sessions;
  name = "hyprland";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "applications"
    "root"
    "portals"
  ];
  required_realizations = [ "root" ];
  settings = structure "hyprland" {
    package = field type.derivation { default = hyprland; };
    command = field type.text { default = default_command; };
    portal = field (type.option type.derivation) {
      default = xdg-desktop-portal-hyprland;
    };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package portal;
      start = { inherit (settings) command; };
      portal_backends = map portal_backend (optional (portal != null) portal);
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
      interface = {
        inherit start;
        realization = {
          applications = {
            inherit (start) command;
            inherit desktop_entry;
          };
          root = [
            {
              programs = [
                (session_entry start)
                (session_free_package package)
                xwayland
              ];
              privileged_programs = [ privileged_program ];
              directories = map socket_directory socket_paths;
            }
          ];
          portals = [ { backends = portal_backends; } ];
        };
      };
    };
}
