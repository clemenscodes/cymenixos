{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  containers = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) containers.markers;
  error_location = settings_error: {
    inherit (settings_error) variant path;
  };
  error_locations =
    value:
    let
      arguments = {
        type = containers.settings;
        inherit value;
      };
      type_errors = type.errors arguments;
      rule_errors = type.specification_errors arguments;
      type_conformity = type_errors == [ ];
      settings_errors = if type_conformity then rule_errors else type_errors;
    in
    map error_location settings_errors;
  filled =
    value:
    filling {
      type = containers.settings;
      inherit value;
    };
  mismatch_locations = path: [
    {
      variant = "type_mismatch";
      inherit path;
    }
  ];
in
[
  {
    name = "the engines of containers are an entry named engine";
    outcome = containers.entry;
    expectation = "engine";
  }
  {
    name = "an engine of containers is an option a flavor may leave out";
    outcome = containers.adapters.name;
    expectation = "multiple";
  }
  {
    name = "replacing an engine of containers costs an activation";
    outcome = containers.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the engines of containers belong to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the containers run with the authority of the account by default";
    outcome = (filled { }).authority;
    expectation = "account";
  }
  {
    name = "an engine prunes nothing by default";
    outcome = (filled { }).pruning;
    expectation = null;
  }
  {
    name = "an engine that prunes does so at three in the morning by default";
    outcome = (filled { pruning = { }; }).pruning;
    expectation = {
      hour = 3;
      minute = 0;
      images = "dangling";
      volume_removal = false;
      age = null;
    };
  }
  {
    name = "a pruning within the hours and minutes of a day conforms";
    outcome = error_locations {
      authority = "machine";
      pruning = {
        hour = 23;
        minute = 59;
      };
    };
    expectation = [ ];
  }
  {
    name = "a pruning at an hour beyond the day is refused";
    outcome = error_locations {
      authority = "machine";
      pruning.hour = 24;
    };
    expectation = mismatch_locations [
      "pruning"
      "hour"
    ];
  }
  {
    name = "a pruning at a minute beyond the hour is refused";
    outcome = error_locations {
      authority = "machine";
      pruning.minute = 60;
    };
    expectation = mismatch_locations [
      "pruning"
      "minute"
    ];
  }
  {
    name = "the authority of the machine and of the account conform";
    outcome = map (authority: error_locations { inherit authority; }) [
      "machine"
      "account"
    ];
    expectation = [
      [ ]
      [ ]
    ];
  }
  {
    name = "an authority beside the machine and the account is refused";
    outcome = error_locations { authority = "root"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "authority" ];
      }
    ];
  }
  {
    name = "a setting that an engine of containers does not declare is refused";
    outcome = error_locations { storage_driver = "overlay"; };
    expectation = [
      {
        variant = "field_excess";
        path = [ "storage_driver" ];
      }
    ];
  }
  {
    name = "an engine of the accounts that prunes is refused by the port";
    outcome = error_locations { pruning = { }; };
    expectation = mismatch_locations [ "pruning" ];
  }
  {
    name = "an engine of the accounts with subnets is refused by the port";
    outcome = error_locations {
      network.subnets = [
        {
          address = "10.89.0.0/16";
          gateway = "10.89.0.1";
        }
      ];
    };
    expectation = mismatch_locations [
      "network"
      "subnets"
    ];
  }
  {
    name = "an engine of the machine that prunes conforms";
    outcome = error_locations {
      authority = "machine";
      pruning = { };
    };
    expectation = [ ];
  }
  {
    name =
      "a pruning with an age that removes volumes conforms to the port,"
      + " whose adapters refuse what their tool cannot";
    outcome = error_locations {
      authority = "machine";
      pruning = {
        volume_removal = true;
        age.milliseconds = 3600000;
      };
    };
    expectation = [ ];
  }
  {
    name = "an engine states no subnets by default";
    outcome = (filled { }).network.subnets;
    expectation = [ ];
  }
  {
    name = "a subnet without its gateway misses a field";
    outcome = error_locations {
      network.subnets = [ { address = "10.89.0.0/16"; } ];
    };
    expectation = [
      {
        variant = "field_absence";
        path = [
          "network"
          "subnets"
          0
          "gateway"
        ];
      }
    ];
  }
]
