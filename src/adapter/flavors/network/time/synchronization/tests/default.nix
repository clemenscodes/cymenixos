{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  synchronization = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = synchronization.settings;
        inherit value;
      }
    );
  filled = filling {
    type = synchronization.settings;
    value = { };
  };
in
[
  {
    name = "a synchronization queries the public pool of NTP by default";
    outcome = filled.servers;
    expectation = [ "pool.ntp.org" ];
  }
  {
    name = "a synchronization with servers of its own conforms";
    outcome = errors { servers = [ "time.example.org" ]; };
    expectation = [ ];
  }
  {
    name = "a server that is a number is no text";
    outcome = errors { servers = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a synchronization is no setting that the port does not declare";
    outcome = errors { interval = 64; };
    expectation = [ "field_excess" ];
  }
]
