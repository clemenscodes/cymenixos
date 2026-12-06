{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.disks {
  adapter = "image";
}
