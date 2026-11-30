_:
let
  inherit (builtins) match;
  copy_pattern = ".*/dbus/share/dbus-1/session.conf > \"\\$out\".*";
  include_text = "include ignore_missing=\"yes\">/etc/dbus-1/session.conf";
  drop_pattern = ".*--fixed-strings.*${include_text}</include>.*";
  session_configuration = import ../. {
    dbus = "/dbus";
    stdenvNoCC.mkDerivation = attributes: attributes;
  };
in
[
  {
    name = "the session configuration of D-Bus is named for its file";
    outcome = session_configuration.name;
    expectation = "dbus-session.conf";
  }
  {
    name = "the session configuration is built without a source to unpack";
    outcome = session_configuration.dontUnpack;
    expectation = true;
  }
  {
    name = "the session configuration is built without an installation phase";
    outcome = session_configuration.dontInstall;
    expectation = true;
  }
  {
    name = "the build copies the session configuration of the package of D-Bus";
    outcome = match copy_pattern session_configuration.buildPhase != null;
    expectation = true;
  }
  {
    name = "the build drops the include of the configuration below /etc";
    outcome = match drop_pattern session_configuration.buildPhase != null;
    expectation = true;
  }
]
