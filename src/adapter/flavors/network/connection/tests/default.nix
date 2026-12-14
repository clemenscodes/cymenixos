{ cymenixos, fixture }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.nodes."flavors/network/connection") port;
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = port.settings;
        inherit value;
      }
    );
  filled = filling {
    type = port.settings;
    value = { };
  };
  home = {
    name = "home";
    passphrase = fixture.secret;
  };
  filled_network =
    (filling {
      type = port.settings;
      value.wifi.networks.home = home;
    }).wifi.networks.home;
in
[
  {
    name = "a connection manages wwan, wifi and ethernet by default";
    outcome = filled.managed_device_kinds;
    expectation = [
      "wwan"
      "wifi"
      "ethernet"
    ];
  }
  {
    name = "a connection joins no wifi network by default";
    outcome = filled.wifi;
    expectation = {
      networks = { };
    };
  }
  {
    name = "a wifi network states the secret of its passphrase, and a number is refused";
    outcome = map errors [
      { wifi.networks.home = home; }
      {
        wifi.networks.home = home // {
          passphrase = 1;
        };
      }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "a connection keeps no directory of persistence of its own";
    outcome = filled ? persistent_state_directory;
    expectation = false;
  }
  {
    name = "a connection that depends on a resolution may go without one";
    outcome = port.dependencies.name_resolution.variant;
    expectation = "option";
  }
  {
    name =
      "a wifi network addresses both versions of the internet protocol"
      + " automatically by default";
    outcome = filled_network.addressing;
    expectation = {
      internet_protocol_version_4 = "automatic";
      internet_protocol_version_6 = "automatic";
      fixed_address_version_4 = null;
    };
  }
  {
    name = "a connection with a wifi network and a device kind conforms";
    outcome = errors {
      managed_device_kinds = [ "wifi" ];
      wifi.networks.home = home;
    };
    expectation = [ ];
  }
  {
    name = "a kind of device that the port does not name is refused";
    outcome = errors { managed_device_kinds = [ "bluetooth" ]; };
    expectation = [ "type_mismatch" ];
  }
]
