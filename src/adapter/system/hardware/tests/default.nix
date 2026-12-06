{ cymenixos, ... }:
let
  processor = import ../processor { inherit cymenixos; };
  model = import ../model { inherit cymenixos; };
  disks = import ../disks { inherit cymenixos; };
  network_interfaces = import ../network_interfaces { inherit cymenixos; };
in
[
  {
    name = "a machine that states its hardware states its processor";
    outcome = processor.presence.name;
    expectation = "requirement";
  }
  {
    name = "a change of the adapter of the processor needs a reboot";
    outcome = processor.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the model of a machine may be left out";
    outcome = model.presence.name;
    expectation = "option";
  }
  {
    name = "a machine that states its hardware names its disks as entries";
    outcome = disks.adapters.name;
    expectation = "multiple";
  }
  {
    name = "the network interfaces of a machine may be left out";
    outcome = network_interfaces.presence.name;
    expectation = "option";
  }
]
