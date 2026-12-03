{
  core,
  dbus,
  gnugrep,
  writeShellApplication,
}:
let
  inherit (core) process;
  presence = writeShellApplication {
    name = "bus-name-presence";
    runtimeInputs = [
      dbus
      gnugrep
    ];
    text = ''
      if [ ! -S /run/dbus/system_bus_socket ]; then
        exit 1
      fi
      dbus-send --system --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
        org.freedesktop.DBus.NameHasOwner "string:$1" |
        grep --quiet "boolean true"
    '';
  };
in
bus_name: {
  variant = "probe";
  probe = process.invocation "${presence}/bin/bus-name-presence" [
    bus_name
  ];
}
