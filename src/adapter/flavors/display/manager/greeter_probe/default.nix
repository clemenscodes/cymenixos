{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatStringsSep;
  inherit (cymenixos) family process;
  inherit (cymenixos.packages) lib writeShellApplication;
  inherit (lib) escapeShellArg getExe;
  session_file = name: "/usr/share/wayland-sessions/${name}.desktop";
  session_probe =
    sessions:
    let
      session_names = attrNames sessions;
      session_files = concatStringsSep " " (
        map (name: escapeShellArg (session_file name)) session_names
      );
      program = writeShellApplication {
        name = "greeter-session-probe";
        text = ''
          sessions=(/usr/share/wayland-sessions/*)
          expected_sessions=(${session_files})
          if [ "''${sessions[*]}" != "''${expected_sessions[*]}" ]; then
            echo "probe: greeter sessions: ''${sessions[*]}"
            exit 1
          fi
        '';
      };
    in
    {
      name = "greeter_session";
      invocation = process.invocation (getExe program) [ ];
      expectation = "greeter lists ${concatStringsSep ", " session_names} only";
    };
in
family { probe = session_probe; }
