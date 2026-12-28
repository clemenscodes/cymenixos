{ cymenixos, ... }:
let
  inherit (builtins) elemAt head;
  inherit (cymenixos)
    filling
    type
    ;
  packages = {
    coreutils = "/coreutils";
    seatd = "/seatd";
    inherit (cymenixos.packages) lib;
  };
  seatd = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  stated_settings =
    value:
    filling {
      type = seatd.settings;
      inherit value;
    };
  settings = stated_settings { };
  yielded =
    login:
    seatd.implementation {
      inherit settings;
      dependencies = { inherit login; };
    };
  debugging_service =
    head
      (head
        (seatd.implementation {
          settings = stated_settings { log.level = "debugging"; };
          dependencies.login = null;
        }).interface.realization.services
      ).services;
  settings_errors =
    value:
    map error_variant (
      type.errors {
        type = seatd.settings;
        inherit value;
      }
    );
  agetty_login.seats = false;
  elogind_login.seats = true;
  inherit ((yielded agetty_login).interface) realization;
  offer_value = position: head realization.${elemAt seatd.realizations position};
  service = head (offer_value 0).services;
  argument_text = argument: argument.text;
  error_variant = adapter_error: adapter_error.variant;
in
[
  {
    name = "seatd offers the services, the authorization and the root of the interface linux";
    outcome = seatd.realizations;
    expectation = [
      "services"
      "authorization"
      "root"
    ];
  }
  {
    name = "seatd runs its daemon with the group of its socket and its own level of the log";
    outcome = {
      inherit (service) name;
      inherit (service.invocation) program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "seatd";
      program = "/seatd/bin/seatd";
      arguments = [
        "-g"
        "seat"
      ];
    };
  }
  {
    name = "seatd retains the level of its own log by default";
    outcome = settings.log.level;
    expectation = null;
  }
  {
    name = "a stated level of the log reaches the arguments of the daemon";
    outcome = map argument_text debugging_service.invocation.arguments;
    expectation = [
      "-g"
      "seat"
      "-l"
      "debug"
    ];
  }
  {
    name = "a level of the log seatd does not know is refused";
    outcome = settings_errors { log.level = "verbose"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "seatd is ready once its socket exists";
    outcome = {
      inherit (service.readiness) variant;
      inherit (service.readiness.probe) program;
      arguments = map argument_text service.readiness.probe.arguments;
    };
    expectation = {
      variant = "probe";
      program = "/coreutils/bin/test";
      arguments = [
        "-S"
        "/run/seatd.sock"
      ];
    };
  }
  {
    name = "seatd realizes the use of the seat through the group seat";
    outcome = (offer_value 1).realizations;
    expectation = [
      {
        resource_name = "seat";
        actions = [ "use" ];
        group = "seat";
      }
    ];
  }
  {
    name = "seatd writes the group seat in the root";
    outcome = (offer_value 2).groups;
    expectation = [ "seat" ];
  }
  {
    name = "seatd serves a flavor without a login";
    outcome = (yielded null) ? interface;
    expectation = true;
  }
  {
    name = "seatd beside a login that manages the seats is a second manager";
    outcome = map error_variant (yielded elogind_login).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the error of a second manager names the key of the adapter";
    outcome = (head (yielded elogind_login).errors).path;
    expectation = [ "adapter" ];
  }
]
