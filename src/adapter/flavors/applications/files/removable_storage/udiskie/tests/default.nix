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
  udiskie =
    cymenixos.tree.nodes."flavors/applications/files/removable_storage".adapters.udiskie;
  absent_dependencies = {
    removable_storage = { };
    notifications = null;
    panels = { };
    terminals = { };
  };
  implementation_options =
    {
      settings_value ? { },
      dependencies ? { },
    }:
    let
      outcome = udiskie.implementation {
        node = { };
        settings = cymenixos.filling {
          type = udiskie.settings;
          value = settings_value;
        };
        dependencies = absent_dependencies // dependencies;
      };
      files = contribution.values [ "files" ] (fixture.implementation_values outcome);
    in
    (head files).source;
  service_panel.notifications.sender = "fixture-sender";
  silent_panel.notifications = null;
  terminal = {
    application.command = "fixture-terminal";
    default = true;
  };
  terminal_program = cymenixos.packages.writeShellApplication {
    name = "udiskie-terminal";
    text = ''
      directory="$1"
      cd "$directory"
      exec fixture-terminal
    '';
  };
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
    name = "udiskie mounts storage, announces none without a service and shows no tray by default";
    outcome = configuration storage;
    expectation = stated_configuration {
      automount = true;
      notify = false;
      tray = false;
    };
  }
  {
    name = "an automatic tray of udiskie shows its icon only for storage";
    outcome = configuration (storage_instance {
      tray = "automatic";
    });
    expectation = stated_configuration {
      automount = true;
      notify = false;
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
      notify = false;
      tray = true;
    };
  }
  {
    name = "udiskie announces storage through the notifications or a panel that serves them";
    outcome = {
      notifications = implementation_options {
        dependencies.notifications.sender = "fixture-sender";
      };
      panel = implementation_options {
        dependencies.panels.fixture = service_panel;
      };
      silent_panel = implementation_options {
        dependencies.panels.fixture = silent_panel;
      };
      declined = implementation_options {
        settings_value.notification = false;
        dependencies.panels.fixture = service_panel;
      };
    };
    expectation =
      let
        options =
          notify:
          stated_configuration {
            automount = true;
            inherit notify;
            tray = false;
          };
      in
      {
        notifications = options true;
        panel = options true;
        silent_panel = options false;
        declined = options false;
      };
  }
  {
    name = "the default terminal of the person opens in the directory of a mounted storage";
    outcome = {
      terminal = implementation_options {
        dependencies.terminals.fixture = terminal;
      };
      declined = implementation_options {
        settings_value.terminal = "absence";
        dependencies.terminals.fixture = terminal;
      };
    };
    expectation = {
      terminal = stated_configuration {
        automount = true;
        notify = false;
        tray = false;
        terminal = "${terminal_program}/bin/udiskie-terminal";
      };
      declined = stated_configuration {
        automount = true;
        notify = false;
        tray = false;
      };
    };
  }
  {
    name = "an instance of udiskie has no errors";
    outcome = storage.errors;
    expectation = [ ];
  }
]
