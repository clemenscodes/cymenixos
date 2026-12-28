{ cymenixos, ... }:
let
  inherit (cymenixos) family process;
  inherit (cymenixos.packages)
    coreutils
    dbus
    gnugrep
    lib
    libnotify
    util-linux
    writeShellApplication
    ;
  inherit (lib) escapeShellArg getExe;
  probe = name: program: expectation: {
    inherit name expectation;
    invocation = process.invocation (getExe program) [ ];
  };
  notification_probes =
    {
      account,
      service_name,
      owner_pattern,
    }:
    let
      account_text = escapeShellArg account;
      setpriv_prefix = "setpriv --reuid=${account_text} --regid=${account_text} --init-groups";
      session_bus = ''
        account_identifier=$(id --user ${account_text})
        bus="unix:path=/run/user/$account_identifier/bus"
      '';
      runtime_inputs = [
        coreutils
        dbus
        gnugrep
        util-linux
      ];
      notification_program = writeShellApplication {
        name = "notification-probe";
        runtimeInputs = runtime_inputs ++ [ libnotify ];
        text = ''
          ${session_bus}
          owner_answer=$(${setpriv_prefix} \
            env DBUS_SESSION_BUS_ADDRESS="$bus" \
            dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
            org.freedesktop.DBus.NameHasOwner string:org.freedesktop.Notifications)
          if ! grep --quiet "boolean true" <<< "$owner_answer"; then
            echo "probe: no service of the notifications on the session bus of ${account}"
            exit 1
          fi
          ${setpriv_prefix} \
            env DBUS_SESSION_BUS_ADDRESS="$bus" \
            notify-send --expire-time 1000 probe "a notification of the probe"
        '';
      };
      service_program = writeShellApplication {
        name = "notification-service-probe";
        runtimeInputs = runtime_inputs;
        text = ''
          ${session_bus}
          bus_request() {
            ${setpriv_prefix} \
              env DBUS_SESSION_BUS_ADDRESS="$bus" dbus-send --session \
              --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
              "org.freedesktop.DBus.$1" "''${@:2}"
          }
          owner_reply=$(bus_request GetConnectionUnixProcessID \
            string:org.freedesktop.Notifications)
          owner_field=$(grep --only-matching --extended-regexp 'uint32 [0-9]+' \
            <<< "$owner_reply")
          owner=''${owner_field#uint32 }
          owner_command=$(tr '\0' ' ' < "/proc/$owner/cmdline")
          if ! grep --quiet ${escapeShellArg owner_pattern} <<< "$owner_command"; then
            echo "probe: notifications of ${account} served by $owner_command"
            exit 1
          fi
          activatable_names=$(bus_request ListActivatableNames)
          if grep --quiet --line-regexp --extended-regexp \
            '[[:space:]]*string "org[.]freedesktop[.]Notifications"' \
            <<< "$activatable_names"; then
            echo "probe: second notification service activatable for ${account}"
            exit 1
          fi
        '';
      };
    in
    [
      (probe "notification" notification_program "notification sent by ${account}")
      (probe "notification_service" service_program
        "notifications served by ${service_name} of ${account} only"
      )
    ];
in
family { probes = notification_probes; }
