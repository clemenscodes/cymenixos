{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  containers = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) containers.markers;
  error_place = settings_error: {
    inherit (settings_error) variant path;
  };
  error_places =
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
    map error_place settings_errors;
  filled =
    value:
    filling {
      type = containers.settings;
      inherit value;
    };
  default_pruning =
    (filled {
      authority = "machine";
      pruning = { };
    }).pruning;
  pruning_arguments =
    pruning:
    let
      task = containers.pruning_task {
        program = "/engine/bin/engine";
        engine = "docker";
        inherit pruning;
      };
    in
    map (argument: argument.text) task.invocation.arguments;
  mismatch_places = path: [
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
    outcome = containers.presence.name;
    expectation = "option";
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
      volumes = "retention";
      age = null;
    };
  }
  {
    name = "a pruning within the hours and minutes of a day conforms";
    outcome = error_places {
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
    outcome = error_places {
      authority = "machine";
      pruning.hour = 24;
    };
    expectation = mismatch_places [
      "pruning"
      "hour"
    ];
  }
  {
    name = "a pruning at a minute beyond the hour is refused";
    outcome = error_places {
      authority = "machine";
      pruning.minute = 60;
    };
    expectation = mismatch_places [
      "pruning"
      "minute"
    ];
  }
  {
    name = "the authority of the machine and of the account conform";
    outcome = map (authority: error_places { inherit authority; }) [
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
    outcome = error_places { authority = "root"; };
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "authority" ];
      }
    ];
  }
  {
    name = "a setting that an engine of containers does not declare is refused";
    outcome = error_places { storage_driver = "overlay"; };
    expectation = [
      {
        variant = "field_excess";
        path = [ "storage_driver" ];
      }
    ];
  }
  {
    name = "an engine of the accounts that prunes is refused by the port";
    outcome = error_places { pruning = { }; };
    expectation = mismatch_places [ "pruning" ];
  }
  {
    name = "an engine of the accounts with subnets is refused by the port";
    outcome = error_places {
      network.subnets = [
        {
          address = "10.89.0.0/16";
          gateway = "10.89.0.1";
        }
      ];
    };
    expectation = mismatch_places [
      "network"
      "subnets"
    ];
  }
  {
    name = "an engine of the machine that prunes conforms";
    outcome = error_places {
      authority = "machine";
      pruning = { };
    };
    expectation = [ ];
  }
  {
    name = "the port builds the task of pruning of every engine from its program";
    outcome =
      let
        task = containers.pruning_task {
          program = "/engine/bin/engine";
          engine = "docker";
          pruning = default_pruning;
        };
      in
      {
        inherit (task) name time;
        inherit (task.invocation) program;
        arguments = map (argument: argument.text) task.invocation.arguments;
      };
    expectation = {
      name = "container_pruning_docker";
      time = {
        hour = 3;
        minute = 0;
      };
      program = "/engine/bin/engine";
      arguments = [
        "system"
        "prune"
        "--force"
      ];
    };
  }
  {
    name = "a pruning of every image, the volumes and an age adds their flags";
    outcome = pruning_arguments (
      default_pruning
      // {
        images = "all";
        volumes = "removal";
      }
    );
    expectation = [
      "system"
      "prune"
      "--force"
      "--all"
      "--volumes"
    ];
  }
  {
    name = "a pruning with an age removes only what is older than its seconds";
    outcome = pruning_arguments (
      default_pruning // { age.milliseconds = 5400000; }
    );
    expectation = [
      "system"
      "prune"
      "--force"
      "--filter"
      "until=5400s"
    ];
  }
  {
    name = "a pruning with an age that removes volumes is refused";
    outcome = error_places {
      authority = "machine";
      pruning = {
        volumes = "removal";
        age.milliseconds = 3600000;
      };
    };
    expectation = mismatch_places [
      "pruning"
      "age"
    ];
  }
  {
    name = "an engine states no subnets by default";
    outcome = (filled { }).network.subnets;
    expectation = [ ];
  }
  {
    name = "a subnet without its gateway misses a field";
    outcome = error_places {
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
