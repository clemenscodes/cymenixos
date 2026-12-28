{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field;
  flavor_location = flavor_port: type.map (type.adapter flavor_port);
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.installation;
  markers = [ cymenixos.authority.machine_marker ];
  dependencies = {
    flavors = type.collection ports.flavors;
    users = type.option (type.adapter ports.system.users);
    kernels = flavor_location ports.flavors.startup.kernel;
    initramfs = flavor_location ports.flavors.startup.initramfs;
    inits = flavor_location ports.flavors.startup.init;
    authorizations = flavor_location ports.flavors.security.authorization;
    account_services = flavor_location ports.flavors.session.account_services;
    disks = type.option (type.adapter ports.system.storage.disks);
  };
  interface = structure "platform interface" {
    generation = field type.derivation { };
    default_flavor = field type.text { };
    flavors = field (type.map type.opaque) { };
    flavor_order = field (type.list type.text) { };
    homes = field (type.map type.opaque) { };
    manifests = field (type.map type.opaque) { };
    bootloader = field type.opaque { default = null; };
    command = field type.derivation { };
  };
}
