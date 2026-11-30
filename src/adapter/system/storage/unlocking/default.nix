{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (core.storage.structures) block_device;
in
port {
  adapter_cost = cost.installation;
  markers = [ core.authority.machine_marker ];
  dependencies = {
    factors = type.map (type.adapter ports.system.storage.unlocking.factors);
  };
  reception.structure = structure "unlocking work" {
    partitions =
      structure.field (type.list core.storage.structures.encrypted_partition)
        { default = [ ]; };
  };
  settings = structure "unlocking" {
    policy = structure.field core.authentication.policy { cost = cost.reboot; };
    recovery = structure.field (type.option core.authentication.policy) {
      default = null;
      cost = cost.reboot;
    };
  };
  interface = structure "unlocking interface" {
    devices = structure.field (type.map block_device) { };
  };
}
