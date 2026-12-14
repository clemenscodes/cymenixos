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
    interface = "test_system";
    image = "/boot/kernel";
    parameters = [ ];
  };
in
[
  {
    name = "every flavor requires a kernel";
    outcome = kernel.adapters.name;
    expectation = "required";
  }
  {
    name = "replacing the kernel costs a reboot";
    outcome = kernel.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the kernel states the interface of the system and its marker";
    outcome = {
      interface = kernel.interface.fields ? interface;
      markers = map (marker: marker.name) kernel.markers;
    };
    expectation = {
      interface = true;
      markers = [
        "authority.machine"
        "startup.kernel"
      ];
    };
  }
  {
    name = "an interface without the interface of the system misses a field";
    outcome = errors (removeAttrs interface [ "interface" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "an interface with an image and parameters conforms";
    outcome = errors interface;
    expectation = [ ];
  }
  {
    name = "an interface without its image misses a field";
    outcome = errors (removeAttrs interface [ "image" ]);
    expectation = [ "field_absence" ];
  }
  {
    name = "the interface of a kernel knows no modules, which only a system knows";
    outcome = errors (interface // { modules = cymenixos.packages.hello; });
    expectation = [ "field_excess" ];
  }
  {
    name = "the settings of a kernel know no modules, which only a system knows";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = kernel.settings;
        value.modules.start = [ "virtio_pci" ];
      }
    );
    expectation = [ "field_excess" ];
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
