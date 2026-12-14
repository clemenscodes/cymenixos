{ stdenvNoCC }:
stdenvNoCC.mkDerivation {
  name = "absent-service-manager";
  meta.platforms = [ ];
  buildCommand = ''
    echo "error: absent-service-manager: the platform builds every package without systemd" >&2
    exit 1
  '';
}
