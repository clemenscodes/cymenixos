{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  token = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
in
[
  {
    name = "a hardware token is an option of its flavor";
    outcome = token.adapters.name;
    expectation = "list";
  }
  {
    name = "a flavor selects its hardware tokens side by side as a list of adapters";
    outcome = {
      cardinality = token.adapters.name;
      inherit (token) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a hardware token costs an activation";
    outcome = token.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a hardware token belongs to the machine";
    outcome = map marker_name token.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a hardware token depends on no port and states no settings";
    outcome = {
      inherit (token) dependencies;
      settings = token.settings.fields;
    };
    expectation = {
      dependencies = { };
      settings = { };
    };
  }
  {
    name =
      "a hardware token states no module of pkcs11 and no program of decryption or of"
      + " signature by default";
    outcome = filling {
      type = token.interface;
      value = { };
    };
    expectation = {
      pkcs11_module = null;
      decryption_program = null;
      signature = {
        image_program = null;
        file_program = null;
      };
    };
  }
  {
    name = "a hardware token states its programs that sign images and files";
    outcome = type.errors {
      type = token.interface;
      value.signature = {
        image_program = "/bin/image_signature";
        file_program = "/bin/file_signature";
      };
    };
    expectation = [ ];
  }
  {
    name = "a hardware token states the path of its module of pkcs11";
    outcome = type.errors {
      type = token.interface;
      value.pkcs11_module = "/lib/libykcs11.so";
    };
    expectation = [ ];
  }
  {
    name = "a hardware token receives the programs of an arrival and the prompts of a passphrase";
    outcome = filling {
      type = cymenixos.linux.structures.channels.tokens;
      value = { };
    };
    expectation = {
      arrival.programs = [ ];
      passphrase.prompts = [ ];
    };
  }
]
