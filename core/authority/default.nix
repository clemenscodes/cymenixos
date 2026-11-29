{module_system}: {
  machine_marker = module_system.marker "authority.machine";
  account_marker = module_system.marker "authority.account";
  machine = {
    variant = "authority";
    name = "machine";
  };
  account = account_name: {
    variant = "authority";
    name = "account";
    inherit account_name;
  };
}
