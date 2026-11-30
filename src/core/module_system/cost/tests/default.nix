{ module_system }:
let
  inherit (module_system) cost;
in
[
  {
    name = "the installation ranks above the migration";
    outcome = cost.installation.rank > cost.migration.rank;
    expectation = true;
  }
  {
    name = "the reboot ranks above the activation";
    outcome = cost.reboot.rank > cost.activation.rank;
    expectation = true;
  }
]
