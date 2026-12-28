{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  printing = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) printing.markers;
  error_locations =
    value:
    map
      (settings_error: {
        inherit (settings_error) variant path;
      })
      (
        type.errors {
          type = printing.settings;
          inherit value;
        }
      );
  default_settings = filling {
    type = printing.settings;
    value = { };
  };
  network_settings = filling {
    type = printing.settings;
    value = {
      browsing = false;
      default_sharing = "network";
      addresses.clients = [ "192.168.1.0/24" ];
    };
  };
in
[
  {
    name = "printing costs an activation to change";
    outcome = printing.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "printing is an option a flavor may leave out";
    outcome = printing.adapters.name;
    expectation = "optional";
  }
  {
    name = "printing belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a print server reads nothing of its flavor, since its adapter states that";
    outcome = printing.dependencies;
    expectation = { };
  }
  {
    name = "the locale belongs to the adapter, never the port";
    outcome = error_locations { locale = null; };
    expectation = [
      {
        variant = "field_excess";
        path = [ "locale" ];
      }
    ];
  }
  {
    name = "a print server states no browsing and no addresses by default";
    outcome = {
      inherit (default_settings) browsing addresses;
    };
    expectation = {
      browsing = null;
      addresses = {
        server = null;
        clients = null;
      };
    };
  }
  {
    name = "a print server that stops browsing retains its other defaults";
    outcome = {
      inherit (network_settings) browsing default_sharing;
      inherit (network_settings.addresses) server clients;
    };
    expectation = {
      browsing = false;
      default_sharing = "network";
      server = null;
      clients = [ "192.168.1.0/24" ];
    };
  }
  {
    name = "a browsing that is no boolean is refused";
    outcome = error_locations { browsing = "sometimes"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "browsing" ];
      }
    ];
  }
  {
    name = "a sharing scope beside the machine and the network is refused";
    outcome = error_locations { default_sharing = "world"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "default_sharing" ];
      }
    ];
  }
  {
    name = "an address of the server that is a single text is refused";
    outcome = error_locations { addresses.server = "127.0.0.1:631"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "addresses"
          "server"
        ];
      }
    ];
  }
  {
    name = "a setting that the print server does not declare is refused";
    outcome = error_locations { unknown = true; };
    expectation = [
      {
        variant = "field_excess";
        path = [ "unknown" ];
      }
    ];
  }
]
