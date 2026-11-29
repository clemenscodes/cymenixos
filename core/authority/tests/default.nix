{core}: let
  inherit (core) authority;
in [
  {
    name = "the markers of the machine and of an account differ";
    outcome = [authority.machine_marker.name authority.account_marker.name];
    expectation = ["authority.machine" "authority.account"];
  }
  {
    name = "the authority of an account names its account";
    outcome = authority.account "alice";
    expectation = {
      variant = "authority";
      name = "account";
      account_name = "alice";
    };
  }
]
