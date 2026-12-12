{ cymenixos, ... }:
let
  inherit (builtins) elem;
  inherit (cymenixos.packages) lib rtkit;
  inherit (lib) optional range;
  inherit (cymenixos)
    adapter
    contribution
    error
    ports
    process
    ;
  inherit (ports.flavors.security) authorization realtime_priority;
  inherit (ports.flavors.services) message_bus;
  daemon_program = "${rtkit}/libexec/rtkit-daemon";
  realtime_action = name: "org.freedesktop.RealtimeKit1.${name}";
  scheduling_realization = {
    resource_name = "realtime_scheduling";
    actions = [ "use" ];
    action_identities = map realtime_action [
      "acquire-real-time"
      "acquire-high-priority"
    ];
  };
  lowest_ceiling = 1;
  highest_ceiling = 98;
  realizable_ceilings = range lowest_ceiling highest_ceiling;
  ceiling_expectation =
    "a ceiling from ${toString lowest_ceiling} to ${toString highest_ceiling}"
    + ", below the priority of rtkit itself";
  ceiling_error =
    ceiling:
    error.mismatch.type {
      path = [ "ceiling" ];
      expectation = ceiling_expectation;
      finding = "the ceiling ${toString ceiling}";
    };
  time_bound_error =
    milliseconds:
    error.mismatch.type {
      path = [
        "time_bound"
        "milliseconds"
      ];
      expectation = "a time bound of at least one millisecond";
      finding = "a time bound of ${toString milliseconds} milliseconds";
    };
in
adapter {
  port = realtime_priority;
  name = "rtkit";
  receivers = [
    ports.flavors.startup.init
    message_bus
    authorization
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, ... }:
    let
      inherit (node) ceiling time_bound;
      inherit (time_bound) milliseconds;
      daemon_priority = ceiling + 1;
      microseconds = milliseconds * 1000;
      ceiling_realization = elem ceiling realizable_ceilings;
      time_bound_realization = milliseconds >= 1;
      ceiling_errors = optional (!ceiling_realization) (ceiling_error ceiling);
      time_bound_errors = optional (!time_bound_realization) (
        time_bound_error milliseconds
      );
      daemon_arguments = [
        "--stderr"
        "--max-realtime-priority=${toString ceiling}"
        "--our-realtime-priority=${toString daemon_priority}"
        "--rttime-usec-max=${toString microseconds}"
      ];
      daemon_invocation = process.invocation daemon_program daemon_arguments;
    in
    {
      errors = ceiling_errors ++ time_bound_errors;
      interface = { inherit ceiling time_bound; };
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "rtkit";
              log.name = "rtkit";
              invocation = daemon_invocation;
              dependencies = [ message_bus ];
            }
          ];
        })
        (contribution message_bus {
          providers = [ rtkit ];
        })
        (contribution authorization {
          providers = [ rtkit ];
          realizations = [ scheduling_realization ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ rtkit ];
          service_accounts = [ { name = "rtkit"; } ];
        })
      ];
    };
}
