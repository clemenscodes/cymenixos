{ cymenixos, ... }:
let
  inherit (builtins) head;
  inherit (cymenixos) filling process type;
  hypervisor = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) hypervisor.markers;
  filled =
    value:
    filling {
      type = hypervisor.settings;
      inherit value;
    };
  error_location = settings_error: {
    inherit (settings_error) variant path;
  };
  error_locations =
    value:
    map error_location (
      type.errors {
        type = hypervisor.settings;
        inherit value;
      }
    );
  mismatch_locations = path: [
    {
      variant = "type_mismatch";
      inherit path;
    }
  ];
  invocation = process.invocation "/usr/bin/lighting" [ "pause" ];
  hook = {
    name = "lighting";
    devices = [ "0000:03:00.0" ];
    start = invocation;
  };
  hook_locations =
    value:
    let
      arguments = {
        type = cymenixos.linux.structures.channels.hypervisor;
        value.hooks = [ value ];
      };
      type_errors = type.errors arguments;
      specification_errors = type.specification_errors arguments;
      type_conformity = type_errors == [ ];
      channel_errors = if type_conformity then specification_errors else type_errors;
    in
    map error_location channel_errors;
  filled_hook =
    head
      (filling {
        type = cymenixos.linux.structures.channels.hypervisor;
        value.hooks = [ { name = "lighting"; } ];
      }).hooks;
in
[
  {
    name = "the hypervisor names no network by default";
    outcome = (filled { }).networks;
    expectation = { };
  }
  {
    name = "the hypervisor is an option a flavor may leave out";
    outcome = hypervisor.adapters.name;
    expectation = "list";
  }
  {
    name = "replacing the hypervisor costs an activation";
    outcome = hypervisor.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the hypervisor belongs to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a flavor selects its hypervisor side by side as a list of adapters";
    outcome = {
      cardinality = hypervisor.adapters.name;
      inherit (hypervisor) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "the guests run with the authority of the account by default";
    outcome = (filled { }).authority;
    expectation = "account";
  }
  {
    name = "a hypervisor offers its guests every device by default";
    outcome = (filled { }).guests;
    expectation = {
      trusted_platform_module = true;
      directory_sharing = true;
      device_redirection = true;
    };
  }
  {
    name = "guests without redirection retain the other offers";
    outcome = (filled { guests.device_redirection = false; }).guests;
    expectation = {
      trusted_platform_module = true;
      directory_sharing = true;
      device_redirection = false;
    };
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
    expectation = mismatch_locations [ "authority" ];
  }
  {
    name = "an offer to the guests is a boolean, never a text";
    outcome = error_locations { guests.trusted_platform_module = "emulation"; };
    expectation = mismatch_locations [
      "guests"
      "trusted_platform_module"
    ];
  }
  {
    name = "a hook of another port names no device and no moment by default";
    outcome = filled_hook;
    expectation = {
      name = "lighting";
      devices = [ ];
      start = null;
      stop = null;
    };
  }
  {
    name = "a hook that names a device by its bus address conforms";
    outcome = hook_locations hook;
    expectation = [ ];
  }
  {
    name = "a device beside a bus address is refused";
    outcome = hook_locations (hook // { devices = [ "03:00.0" ]; });
    expectation = mismatch_locations [
      "hooks"
      0
      "devices"
      0
    ];
  }
  {
    name = "a hook whose argument is a parameter of the kernel is refused";
    outcome = hook_locations (
      hook
      // {
        stop = invocation // {
          arguments = [ (cymenixos.process.argument.kernel_parameter "root") ];
        };
      }
    );
    expectation = mismatch_locations [
      "hooks"
      0
      "stop"
      "arguments"
      0
    ];
  }
  {
    name = "a hook without its name misses a field";
    outcome = hook_locations { inherit (hook) devices start; };
    expectation = [
      {
        variant = "field_absence";
        path = [
          "hooks"
          0
          "name"
        ];
      }
    ];
  }
  {
    name = "a setting that the hypervisor does not declare is refused";
    outcome = error_locations { memory = 4096; };
    expectation = [
      {
        variant = "field_excess";
        path = [ "memory" ];
      }
    ];
  }
]
