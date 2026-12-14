{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.services.message_bus {
  adapter = "dbus";
}
