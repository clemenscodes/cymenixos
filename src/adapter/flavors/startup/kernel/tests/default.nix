{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  kernel = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = kernel.interface;
        inherit value;
      }
    );
  interface = {
    image = "/boot/kernel";
    modules = cymenixos.packages.hello;
    parameters = [ ];
  };
in
[
  {
    name = "every flavor requires a kernel";
    outcome = kernel.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the kernel costs a reboot";
    outcome = kernel.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "an interface with an image, modules and parameters conforms";
    outcome = errors interface;
    expectation = [ ];
  }
  {
    name = "an interface without its image misses a field";
    outcome = errors (removeAttrs interface [ "image" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "modules that are text are no derivation";
    outcome = errors (interface // { modules = "/nix/store/modules"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a parameter that is a number is no text";
    outcome = errors (interface // { parameters = [ 1 ]; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an image that is a list is no text";
    outcome = errors (interface // { image = [ "kernel" ]; });
    expectation = [ "type_mismatch" ];
  }
]
