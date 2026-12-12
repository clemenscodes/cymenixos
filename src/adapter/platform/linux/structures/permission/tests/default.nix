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
    name = "a realization names a group, the messages of the bus or an elevation";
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
        "realizations[0]: realization needs exactly one of group, messages, "
        + "elevation and action_identities, found none"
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
  {
    name = "a realization through an elevation conforms with the group of each condition";
    outcome = realization_errors {
      resource_name = "machine_authority";
      actions = [ "act" ];
      elevation = {
        mechanism = {
          name = "sudo";
          requirements = [ "authentication" ];
        };
        groups = {
          passage = "sudo_passage";
          confirmation = "wheel";
          conjunction = "sudo_conjunction";
        };
      };
    };
    expectation = [ ];
  }
  {
    name = "a realization names no group beside its elevation";
    outcome = realization_errors {
      resource_name = "machine_authority";
      actions = [ "act" ];
      group = "wheel";
      elevation = {
        mechanism.name = "sudo";
        groups = {
          passage = "sudo_passage";
          confirmation = "wheel";
          conjunction = "sudo_conjunction";
        };
      };
    };
    expectation = [ "alternative_excess" ];
  }
  {
    name = "a realization through the identities of the actions of the authority conforms";
    outcome = realization_errors {
      resource_name = "power";
      actions = [ "suspend" ];
      action_identities = [ "org.freedesktop.login1.suspend" ];
    };
    expectation = [ ];
  }
  {
    name = "a realization names no group beside the identities of its actions";
    outcome = realization_errors {
      resource_name = "power";
      actions = [ "suspend" ];
      group = "power";
      action_identities = [ "org.freedesktop.login1.suspend" ];
    };
    expectation = [ "alternative_excess" ];
  }
]
