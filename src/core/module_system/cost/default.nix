let
  ranks = {
    activation = 1;
    reboot = 2;
    migration = 3;
    installation = 4;
  };
  cost_value = name: {
    variant = "cost";
    inherit name;
    rank = ranks.${name};
  };
in
{
  activation = cost_value "activation";
  reboot = cost_value "reboot";
  migration = cost_value "migration";
  installation = cost_value "installation";
}
