{ core }:
let
  processor = import ../processor { inherit core; };
  model = import ../model { inherit core; };
  disks = import ../disks { inherit core; };
  network_interfaces = import ../network_interfaces { inherit core; };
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
    name = "a machine that states its hardware states its disks";
    outcome = disks.presence.name;
    expectation = "requirement";
  }
  {
    name = "the network interfaces of a machine may be left out";
    outcome = network_interfaces.presence.name;
    expectation = "option";
  }
]
