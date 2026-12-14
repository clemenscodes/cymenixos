{ cymenixos }:
cymenixos.lib.x86_64-linux.ports.flavors {
  default_flavor = "console";
  console = ./console;
  rescue = ./rescue;
}
