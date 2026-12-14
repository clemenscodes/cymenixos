{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.system.storage.disks {
  adapter = "memory_image";
}
