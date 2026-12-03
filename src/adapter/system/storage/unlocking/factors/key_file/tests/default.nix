{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  ports.system.startup.bootloader = {
    key = "system.startup.bootloader";
    dependencies = { };
  };
  ports.system.storage.unlocking.factors = {
    key = "system.storage.unlocking.factors.(factor)";
    dependencies = { };
  };
  key_file = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
    };
  };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = key_file.settings;
        inherit value;
      }
    );
  settings = {
    path = "/luks.key";
    source = "/persist/secrets/luks.key";
  };
  outcome = key_file.implementation { inherit settings; };
  contribution_record = contribution: {
    receiver = contribution.receiver.key;
    inherit (contribution) value;
  };
in
[
  {
    name = "a key file with its path and its source conforms";
    outcome = errors settings;
    expectation = [ ];
  }
  {
    name = "a key file without its source misses a field";
    outcome = errors { path = "/luks.key"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a key file without its path misses a field";
    outcome = errors { source = "/persist/secrets/luks.key"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a path that is a number is a type mismatch";
    outcome = errors {
      path = 1;
      inherit (settings) source;
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a key file belongs to the factors and reaches the bootloader";
    outcome = {
      port = key_file.port.key;
      inherit (key_file) name;
      receivers = map (receiver: receiver.key) key_file.receivers;
    };
    expectation = {
      port = "system.storage.unlocking.factors.(factor)";
      name = "key_file";
      receivers = [ "system.startup.bootloader" ];
    };
  }
  {
    name = "the key of a key file is a file at the path of the settings, from its source";
    outcome = outcome.interface;
    expectation.key = {
      origin = "file";
      path = "/luks.key";
      source = "/persist/secrets/luks.key";
    };
  }
  {
    name = "the source of a key file becomes an early file of the bootloader";
    outcome = map contribution_record outcome.contributions;
    expectation = [
      {
        receiver = "system.startup.bootloader";
        value.early_files = [
          {
            path = "/luks.key";
            source = "/persist/secrets/luks.key";
          }
        ];
      }
    ];
  }
  {
    name = "a key file whose source is in the store is refused";
    outcome =
      map (entry: entry.path)
        (key_file.implementation {
          settings = settings // {
            source = "${builtins.storeDir}/abc-luks.key";
          };
        }).errors;
    expectation = [ [ "source" ] ];
  }
  {
    name = "a key file outside the store yields no error";
    outcome = outcome.errors;
    expectation = [ ];
  }
]
