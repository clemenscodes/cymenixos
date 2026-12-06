{ cymenixos, platform }:
let
  inherit (builtins) head toJSON;
  inherit (cymenixos) contribution;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  storage_instance =
    adapter_settings:
    fixture.instance {
      applications.files.removable_storage = {
        adapter = "udiskie";
        adapters.udiskie = adapter_settings;
      };
      key = "files.removable_storage";
      flavor = {
        hardware.peripherals.removable_storage.adapter = "udisks";
        services.message_bus.adapter = "dbus";
        security.authorization.adapter = "polkit";
      };
    };
  storage = storage_instance { };
  values = path: instance: contribution.values path instance.contributions;
  configuration = instance: (head (values [ "files" ] instance)).source;
  stated_configuration =
    program_options:
    "${writeText "config.yml" (toJSON {
      inherit program_options;
    })}";
  service_name = service: service.name;
in
[
  {
    name = "udiskie installs itself for its user";
    outcome = map fixture.program_name (values [ "programs" ] storage);
    expectation = [ "udiskie" ];
  }
  {
    name = "udiskie runs in the graphical session of its user";
    outcome = map service_name (
      values [
        "session"
        "services"
        "graphical_session"
      ] storage
    );
    expectation = [ "udiskie" ];
  }
  {
    name = "udiskie mounts, announces and shows its tray icon only for storage by default";
    outcome = configuration storage;
    expectation = stated_configuration {
      automount = true;
      notify = true;
      tray = "auto";
    };
  }
  {
    name = "a permanent tray of udiskie always shows its icon";
    outcome = configuration (storage_instance {
      tray = "permanent";
    });
    expectation = stated_configuration {
      automount = true;
      notify = true;
      tray = true;
    };
  }
  {
    name = "an instance of udiskie has no errors";
    outcome = storage.errors;
    expectation = [ ];
  }
]
