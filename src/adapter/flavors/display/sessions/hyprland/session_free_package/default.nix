{ stdenvNoCC, package }:
stdenvNoCC.mkDerivation {
  name = "${package.name}-without-sessions";
  buildCommand = ''
    cp --recursive --symbolic-link ${package} "$out"
    chmod --recursive u+w "$out/share"
    rm --recursive "$out/share/wayland-sessions"
  '';
}
