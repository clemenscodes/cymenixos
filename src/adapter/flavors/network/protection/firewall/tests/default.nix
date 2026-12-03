{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  firewall = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = firewall.settings;
        inherit value;
      }
    );
  reception_errors =
    value:
    map variant (
      type.errors {
        type = firewall.reception.structure;
        inherit value;
      }
    );
  filled = filling {
    type = firewall.settings;
    value = { };
  };
  opening = {
    protocol = "transmission_control_protocol";
    port = 22;
  };
in
[
  {
    name = "a firewall opens no port by default";
    outcome = filled.openings;
    expectation = [ ];
  }
  {
    name = "a firewall tracks connections with strictness by default";
    outcome = filled.connection_tracking;
    expectation = "strictness";
  }
  {
    name = "a firewall with an opening and tolerance conforms";
    outcome = errors {
      openings = [ opening ];
      connection_tracking = "tolerance";
    };
    expectation = [ ];
  }
  {
    name = "a tracking that the port does not name is refused";
    outcome = errors { connection_tracking = "laxity"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an opening of another protocol than tcp and udp is refused";
    outcome = errors {
      openings = [ (opening // { protocol = "icmp"; }) ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an opening without its port misses a field";
    outcome = errors { openings = [ { protocol = "user_datagram_protocol"; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an adapter hands the firewall its openings as work";
    outcome = reception_errors { openings = [ opening ]; };
    expectation = [ ];
  }
  {
    name = "an opening that the firewall receives names its protocol";
    outcome = reception_errors { openings = [ { port = 22; } ]; };
    expectation = [ "field_absence" ];
  }
]
