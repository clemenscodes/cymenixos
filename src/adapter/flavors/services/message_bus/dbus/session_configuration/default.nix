{
  dbus,
  service_directory,
  stdenvNoCC,
}:
let
  service_line = "<servicedir>${service_directory}</servicedir>";
in
stdenvNoCC.mkDerivation {
  name = "dbus-session.conf";
  dontUnpack = true;
  buildPhase = ''
    grep --invert-match --fixed-strings \
      '<include ignore_missing="yes">/etc/dbus-1/session.conf</include>' \
      ${dbus}/share/dbus-1/session.conf |
      sed 's|<listen>unix:tmpdir=/tmp</listen>|<listen>unix:runtime=yes</listen>|' |
      sed 's|<standard_session_servicedirs />|&\n  ${service_line}|' \
        > "$out"
    grep --quiet --fixed-strings '<listen>unix:runtime=yes</listen>' "$out"
    grep --quiet --fixed-strings '${service_line}' "$out"
  '';
  dontInstall = true;
}
