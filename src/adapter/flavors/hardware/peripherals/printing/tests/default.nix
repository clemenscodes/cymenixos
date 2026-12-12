{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.ports.flavors.identity) locale;
  printing = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) printing.markers;
  error_places =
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
  network_settings = filling {
    type = printing.settings;
    value = {
      browsing = "inactivity";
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
    outcome = printing.presence.name;
    expectation = "option";
  }
  {
    name = "printing belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a print server reads the locale of the machine";
    outcome =
      printing.dependencies == {
        locale = type.option (type.adapter locale);
      };
    expectation = true;
  }
  {
    name = "a print server states no exception of the locale by default";
    outcome =
      (filling {
        type = printing.settings;
        value = { };
      }).locale;
    expectation = {
      presence = null;
      language_tag = null;
      paper = null;
      formats = {
        time = null;
        numerals = null;
        currency = null;
        measurement = null;
        paper = null;
        collation = null;
        address = null;
        telephone = null;
        names = null;
      };
    };
  }
  {
    name = "a print server may decline the locale of the machine";
    outcome = error_places { locale.presence = "absence"; };
    expectation = [ ];
  }
  {
    name = "a print server announces and finds shared printers by default";
    outcome =
      (filling {
        type = printing.settings;
        value = { };
      }).browsing;
    expectation = "activity";
  }
  {
    name = "a print server that stops browsing keeps its other defaults";
    outcome = {
      inherit (network_settings) browsing default_sharing;
      inherit (network_settings.addresses) server clients;
    };
    expectation = {
      browsing = "inactivity";
      default_sharing = "network";
      server = [ "127.0.0.1:631" ];
      clients = [ "192.168.1.0/24" ];
    };
  }
  {
    name = "a browsing state beside activity and inactivity is refused";
    outcome = error_places { browsing = "sometimes"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "browsing" ];
      }
    ];
  }
  {
    name = "a sharing scope beside the machine and the network is refused";
    outcome = error_places { default_sharing = "world"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "default_sharing" ];
      }
    ];
  }
  {
    name = "an address of the server that is a single text is refused";
    outcome = error_places { addresses.server = "127.0.0.1:631"; };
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
    outcome = error_places { unknown = true; };
    expectation = [
      {
        variant = "field_excess";
        path = [ "unknown" ];
      }
    ];
  }
]
