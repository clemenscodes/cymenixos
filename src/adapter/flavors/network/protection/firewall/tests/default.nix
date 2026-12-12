{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  firewall = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    let
      arguments = {
        type = firewall.settings;
        inherit value;
      };
      type_errors = type.errors arguments;
      rule_errors = type.specification_errors arguments;
      setting_errors = if type_errors == [ ] then rule_errors else type_errors;
    in
    map variant setting_errors;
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
    name = "an opening without a port or a range is refused";
    outcome = errors { openings = [ { protocol = "user_datagram_protocol"; } ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an opening with a port and a range at once is refused";
    outcome = errors {
      openings = [
        (
          opening
          // {
            range = {
              first = 1000;
              last = 2000;
            };
          }
        )
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a range whose first port is greater than its last is refused";
    outcome = errors {
      openings = [
        {
          protocol = "user_datagram_protocol";
          range = {
            first = 2000;
            last = 1000;
          };
        }
      ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an opening admits sources of version 4 and 6 and refuses a text beyond them";
    outcome =
      map (sources: errors { openings = [ (opening // { inherit sources; }) ]; })
        [
          [
            "192.168.178.0/24"
            "fd00::/8"
            "10.0.0.1"
          ]
          [ "192.168.178.0/24 } accept" ]
        ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a firewall filters the reverse path strictly by default";
    outcome = filled.reverse_path.filter;
    expectation = "strictness";
  }
  {
    name = "a firewall trusts no interface beyond the loopback by default";
    outcome = filled.interfaces.trusted;
    expectation = [ ];
  }
  {
    name = "a trusted interface beyond the name of an interface is refused";
    outcome = map (trusted: errors { interfaces = { inherit trusted; }; }) [
      [
        "wg0"
        "podman*"
      ]
      [ "wg0\" accept" ]
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a firewall accepts echo requests, drops its input and forwards by default";
    outcome = {
      inherit (filled) echo_request;
      input = filled.input.policy;
      forwarding = filled.forwarding.policy;
    };
    expectation = {
      echo_request = "acceptance";
      input = "drop";
      forwarding = "acceptance";
    };
  }
  {
    name = "a policy that the firewall does not name is refused";
    outcome = map errors [
      { input.policy = "acceptance"; }
      { forwarding.policy = "laxity"; }
      { reverse_path.filter = "laxity"; }
      { echo_request = "silence"; }
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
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
