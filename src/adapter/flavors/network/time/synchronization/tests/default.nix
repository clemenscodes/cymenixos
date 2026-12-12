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
    expectation = [
      {
        name = "pool.ntp.org";
        kind = "pool";
        burst = "initial";
        authentication = "absence";
      }
    ];
  }
  {
    name = "a synchronization with servers of its own conforms";
    outcome = errors {
      servers = [
        { name = "time.example.org"; }
        {
          name = "nts.example.org";
          kind = "server";
          burst = "absence";
          authentication = "network_time_security";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a server that is a bare text misses its structure";
    outcome = errors { servers = [ "time.example.org" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a kind or an authentication that the port does not name is refused";
    outcome = map errors [
      {
        servers = [
          {
            name = "time.example.org";
            kind = "peer";
          }
        ];
      }
      {
        servers = [
          {
            name = "time.example.org";
            authentication = "key";
          }
        ];
      }
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a synchronization steps by a second in its first three updates by default";
    outcome = filled.step;
    expectation = {
      threshold.milliseconds = 1000;
      limit = 3;
    };
  }
  {
    name = "a synchronization serves no clients by default";
    outcome = filled.clients.networks;
    expectation = [ ];
  }
  {
    name = "a synchronization keeps the clock of the hardware in line by default";
    outcome = filled.hardware_clock.synchronization;
    expectation = true;
  }
  {
    name = "a synchronization is no setting that the port does not declare";
    outcome = errors { interval = 64; };
    expectation = [ "field_excess" ];
  }
]
