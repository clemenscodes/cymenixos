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
  activation = cost_value "activation";
in {
  inherit activation;
  reboot = cost_value "reboot";
  migration = cost_value "migration";
  installation = cost_value "installation";
  maximum = builtins.foldl' (highest: candidate:
    if candidate.rank > highest.rank
    then candidate
    else highest)
  activation;
}
