{ core, platform }:
let
  inherit (core.module_system) type;
  inherit (platform.structures.permission) work;
  realization_errors =
    realization:
    map (stated_error: stated_error.variant) (
      type.specification_errors {
        type = work;
        value.realizations = [ realization ];
        path = [ ];
      }
    );
in
[
  {
    name = "a realization of a group conforms to the work of an authorization";
    outcome = type.errors {
      type = work;
      value.realizations = [
        {
          resource_name = "container_engine";
          actions = [ "administer" ];
          group = "docker";
        }
      ];
    };
    expectation = [ ];
  }
  {
    name = "a realization through the messages of the bus conforms";
    outcome = realization_errors {
      resource_name = "bluetooth";
      actions = [ "use" ];
      messages = [ { destination = "org.bluez"; } ];
    };
    expectation = [ ];
  }
  {
    name = "a realization names a group or the messages of the bus";
    outcome = map core.error.description (
      type.specification_errors {
        type = work;
        value.realizations = [
          {
            resource_name = "container_engine";
            actions = [ "administer" ];
          }
        ];
        path = [ ];
      }
    );
    expectation = [
      (
        "realizations[0]: the realization states exactly one of group and "
        + "messages, and it states none"
      )
    ];
  }
  {
    name = "a realization names no message of the bus beside its group";
    outcome = realization_errors {
      resource_name = "bluetooth";
      actions = [ "use" ];
      group = "bluetooth";
      messages = [ { destination = "org.bluez"; } ];
    };
    expectation = [ "alternative_excess" ];
  }
]
