{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.banner {
  adapter = "console";
  text = "consumer: banner in place";
}
