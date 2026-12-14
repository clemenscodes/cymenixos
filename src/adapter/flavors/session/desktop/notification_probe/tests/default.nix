{ cymenixos }:
let
  notification_probe =
    cymenixos.tree.families."flavors/session/desktop/notification_probe";
  stated_probes = notification_probe.probes {
    account = "alice";
    service_name = "swaync";
    owner_pattern = "swaync";
  };
in
[
  {
    name = "the probes of the notifications send one and name the service that serves them";
    outcome = map (stated_probe: {
      inherit (stated_probe) name expectation;
    }) stated_probes;
    expectation = [
      {
        name = "notification";
        expectation = "notification sent by alice";
      }
      {
        name = "notification_service";
        expectation = "notifications served by swaync of alice only";
      }
    ];
  }
]
