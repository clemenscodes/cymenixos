{module_system}: let
  inherit (module_system) cost;
in [
  {
    name = "the maximum of several costs is the highest";
    outcome = (cost.maximum [cost.reboot cost.migration cost.activation]).name;
    expectation = "migration";
  }
  {
    name = "the maximum of no cost is the activation";
    outcome = (cost.maximum []).name;
    expectation = "activation";
  }
  {
    name = "the installation ranks above the migration";
    outcome = cost.installation.rank > cost.migration.rank;
    expectation = true;
  }
]
