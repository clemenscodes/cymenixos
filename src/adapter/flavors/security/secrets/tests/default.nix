{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos) filling type;
  secrets = import ../. { inherit cymenixos; };
  offers = type.list cymenixos.linux.structures.secrets.offer;
  filled = filling {
    type = offers;
    value = [
      {
        name = "mail/password";
        source = "/store/password";
      }
    ];
  };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = offers;
        inherit value;
      }
    );
  marker_name = marker: marker.name;
in
[
  {
    name = "a secrets port depends on no port, its adapters read the homes of the accounts";
    outcome = attrNames secrets.dependencies;
    expectation = [ ];
  }
  {
    name = "a secrets port belongs to the machine";
    outcome = map marker_name secrets.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a flavor selects its adapters of the secrets side by side as a list";
    outcome = secrets.adapters.name;
    expectation = "list";
  }
  {
    name = "a secrets port states no settings, and its interface is the placement of its adapters";
    outcome = {
      settings = secrets.settings.fields;
      interface = attrNames secrets.interface.fields;
    };
    expectation = {
      settings = { };
      interface = [
        "account_directory"
        "claim"
        "decryption"
        "directory"
      ];
    };
  }
  {
    name = "an offered secret owned by the machine with the mode 0400 is the default";
    outcome = {
      inherit (head filled) owner mode;
    };
    expectation = {
      owner = null;
      mode = "0400";
    };
  }
  {
    name = "an offered secret with its name, its source and its owner conforms";
    outcome = errors [
      {
        name = "mail/password";
        source = "/store/password";
        owner = "alice";
        mode = "0440";
      }
    ];
    expectation = [ ];
  }
  {
    name = "an offered secret without its name and its source misses both fields";
    outcome = errors [ { owner = "alice"; } ];
    expectation = [
      "field_absence"
      "field_absence"
    ];
  }
  {
    name = "an offered secret that is plain text is no offer";
    outcome = errors [ "mail/password" ];
    expectation = [ "type_mismatch" ];
  }
]
