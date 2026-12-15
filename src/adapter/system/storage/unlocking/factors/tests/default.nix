{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  factors = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = factors.interface;
        inherit value;
      }
    );
in
[
  {
    name = "a factor is an entry of any number, and a change is cheap";
    outcome = {
      inherit (factors) entry;
      cardinality = factors.adapters.name;
      cost = factors.adapter_cost.name;
    };
    expectation = {
      entry = "factor";
      cardinality = "multiple";
      cost = "activation";
    };
  }
  {
    name = "a key from the console conforms to the interface of a factor";
    outcome = errors { key.origin = "console"; };
    expectation = [ ];
  }
  {
    name = "a key from a file conforms with its path";
    outcome = errors {
      key = {
        origin = "file";
        path = "/luks.key";
      };
    };
    expectation = [ ];
  }
  {
    name = "a key from the network is a type mismatch";
    outcome = errors { key.origin = "network"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a factor without its key misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a key without its origin misses a field";
    outcome = errors { key.path = "/luks.key"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a key of a card states the salt of its sealing and the recipients of its cards";
    outcome = errors {
      key = {
        origin = "card";
        sealing = {
          salt = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=";
          recipients.matcha = "age1recipient";
        };
      };
    };
    expectation = [ ];
  }
  {
    name = "a sealing without its salt misses a field";
    outcome = errors {
      key = {
        origin = "card";
        sealing.recipients = { };
      };
    };
    expectation = [ "field_absence" ];
  }
]
