{ platform }:
let
  inherit (platform.cymenixos.linux) account_homes;
  offer = entry_names: value: {
    path = [ ];
    inherit entry_names value;
  };
in
[
  {
    name = "the homes of the accounts group the offers of every flavor by the name of the account";
    outcome = account_homes [
      (offer {
        flavor = "desktop";
        user = "alice";
      } { files = [ "first" ]; })
      (offer { flavor = "desktop"; } { files = [ "machine" ]; })
      (offer {
        flavor = "gaming";
        user = "alice";
      } { files = [ "second" ]; })
      (offer {
        flavor = "desktop";
        user = "bob";
      } { files = [ "third" ]; })
    ];
    expectation = {
      alice = [
        { files = [ "first" ]; }
        { files = [ "second" ]; }
      ];
      bob = [ { files = [ "third" ]; } ];
    };
  }
]
