{ core, platform }:
let
  inherit (core.module_system) filling;
  inherit (platform.structures.services) device_work bus_work;
in
[
  {
    name = "an access to devices hands them to no session by default";
    outcome =
      (filling {
        type = device_work;
        value.access = [ { kind_name = "graphics"; } ];
      }).access;
    expectation = [
      {
        kind_name = "graphics";
        accounts = [ ];
        session_marker = null;
      }
    ];
  }
  {
    name = "a message of the bus reaches every interface and member by default";
    outcome =
      (filling {
        type = bus_work;
        value.access = [ { messages = [ { destination = "org.bluez"; } ]; } ];
      }).access;
    expectation = [
      {
        accounts = [ ];
        messages = [
          {
            destination = "org.bluez";
            interface = null;
            member = null;
          }
        ];
      }
    ];
  }
]
