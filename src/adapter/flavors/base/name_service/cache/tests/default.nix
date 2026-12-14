{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  cache = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    stated_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = stated_type;
        inherit value;
      }
    );
  module = {
    type = "derivation";
    outPath = "/nss-mdns";
  };
in
[
  {
    name = "the cache of names of a flavor is an option";
    outcome = cache.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the cache of names costs an activation";
    outcome = cache.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the cache of names belongs to the machine";
    outcome = map marker_name cache.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the cache of names receives the derivations of its modules";
    outcome = errors cymenixos.linux.structures.channels.name_service {
      modules = [ module ];
    };
    expectation = [ ];
  }
  {
    name = "a module of the cache of names that is no derivation is a mismatch";
    outcome = errors cymenixos.linux.structures.channels.name_service {
      modules = [ "/nss-mdns" ];
    };
    expectation = [ "type_mismatch" ];
  }
]
