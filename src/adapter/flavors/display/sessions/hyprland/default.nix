{ cymenixos, ... }:
let
  inherit (packages)
    hyprland
    lib
    runCommand
    writeTextFile
    xdg-desktop-portal-hyprland
    xwayland
    ;
  inherit (lib) hiPrio optional;
  start = {
    desktop_entry = "hyprland.desktop";
    command = "/usr/bin/start-hyprland --no-nixgl --path /usr/bin/Hyprland";
  };
  session_entry = hiPrio (writeTextFile {
    name = "hyprland-session";
    destination = "/share/wayland-sessions/${start.desktop_entry}";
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
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.display.portals
  ];
  settings = structure "hyprland" {
    package = field type.derivation { default = hyprland; };
    portal = field (type.option type.derivation) {
      default = xdg-desktop-portal-hyprland;
    };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package portal;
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
      interface = { inherit start; };
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [
            session_entry
            (session_free_package package)
            xwayland
          ];
          privileged_programs = [ privileged_program ];
        })
        (contribution ports.flavors.display.portals {
          backends = portal_backends;
        })
      ];
    };
}
