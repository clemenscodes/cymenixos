{
  core,
  machine_run,
  packages,
  platform,
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages)
    coreutils
    curl
    gnugrep
    jq
    lib
    moonlight-embedded
    procps
    writeShellApplication
    ;
  inherit (platform.packages) hyprland;
  inherit (lib) getExe recursiveUpdate;
  inherit (core) permission process;
  inherit (permission) condition resources;
  inherit (machine_run)
    report_invocation
    rest_invocation
    retried_step
    session_output_commands
    successor_step
    ;
  report_text = text: report_invocation "probe: ${text}";
  sunshine_log = "/var/log/sunshine/current";
  probe_directory = "/run/remote-stream";
  key_directory = "${probe_directory}/moonlight";
  interface_address = "https://127.0.0.1:47990/api";
  host_address = "127.0.0.1";
  host_program = writeShellApplication {
    name = "remote-stream-host-probe";
    runtimeInputs = [
      coreutils
      curl
      gnugrep
      procps
    ];
    text = ''
      sunshine_process=$(pgrep --uid sunshine --oldest)
      account_identifier=$(id --user alice)
      sound_socket="/run/user/$account_identifier/pulse/native"
      sound_server="PULSE_SERVER=unix:$sound_socket"
      sunshine_environment=$(tr '\0' '\n' < "/proc/$sunshine_process/environ")
      if ! grep --quiet --line-regexp --fixed-strings "$sound_server" \
        <<< "$sunshine_environment"; then
        echo "probe: sound socket of alice missing for sunshine"
        exit 1
      fi
      if ! grep --quiet --fixed-strings "Found H.264 encoder" ${sunshine_log}
      then
        echo "probe: no encoder for sunshine yet"
        exit 1
      fi
      if ! curl --silent --show-error --insecure --output /dev/null \
        "${interface_address}/pin"; then
        echo "probe: sunshine interface not responding yet"
        exit 1
      fi
    '';
  };
  pairing_program = writeShellApplication {
    name = "remote-stream-pairing-probe";
    runtimeInputs = [
      coreutils
      curl
      gnugrep
      jq
      moonlight-embedded
    ];
    text = ''
      mkdir --parents ${key_directory}
      pairing_log=${probe_directory}/pairing.log
      password=$(od --address-radix=n --format=x1 --read-bytes=16 /dev/urandom \
        | tr --delete ' \n')
      pin_source=$(od --address-radix=n --format=u2 --read-bytes=2 /dev/urandom \
        | tr --delete ' \n')
      pin=$(printf '%04d' "$((pin_source % 9999 + 1))")
      credentials="probe:$password"
      json_header="Content-Type: application/json"
      password_request=$(jq --null-input --compact-output \
        --arg password "$password" \
        '{newUsername: "probe", newPassword: $password,
          confirmNewPassword: $password}')
      curl --fail --silent --show-error --insecure --output /dev/null \
        --header "$json_header" --data "$password_request" \
        "${interface_address}/password"
      moonlight pair ${host_address} -keydir ${key_directory} -pin "$pin" \
        > "$pairing_log" 2>&1 &
      pairing_process=$!
      pairing_identifier=""
      for attempt in $(seq 1 100); do
        pairings=$(curl --fail --silent --show-error --insecure \
          --user "$credentials" "${interface_address}/pin")
        pairing_identifier=$(jq --raw-output '.pairings[0].id // empty' \
          <<< "$pairings")
        if [ -n "$pairing_identifier" ]; then
          break
        fi
        echo "probe: no pending pairing (attempt $attempt)"
        sleep 0.1
      done
      if [ -z "$pairing_identifier" ]; then
        echo "probe: no pairing requested by moonlight:"
        cat "$pairing_log"
        exit 1
      fi
      pin_request=$(jq --null-input --compact-output \
        --arg identifier "$pairing_identifier" --arg pin "$pin" \
        '{pairing_id: $identifier, pin: $pin, name: "probe"}')
      pin_response=$(curl --fail --silent --show-error --insecure \
        --user "$credentials" --header "$json_header" --data "$pin_request" \
        "${interface_address}/pin")
      pairing_status=$(jq --raw-output '.status' <<< "$pin_response")
      wait "$pairing_process"
      if [ "$pairing_status" != true ]; then
        echo "probe: pin refused by sunshine: $pin_response"
        cat "$pairing_log"
        exit 1
      fi
      if ! grep --quiet "paired" "$pairing_log"; then
        echo "probe: moonlight not paired:"
        cat "$pairing_log"
        exit 1
      fi
    '';
  };
  stream_program = writeShellApplication {
    name = "remote-stream-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      moonlight-embedded
    ];
    text = ''
      stream_log=${probe_directory}/stream.log
      video_report="Minimum FPS target set to"
      audio_report="Opus initialized"
      ending_report="CLIENT DISCONNECTED"
      moonlight stream ${host_address} -keydir ${key_directory} \
        -platform fake -viewonly -quitappafter -app Desktop \
        > "$stream_log" 2>&1 &
      stream_process=$!
      stream_state=closed
      for attempt in $(seq 1 100); do
        if grep --quiet --fixed-strings "$video_report" ${sunshine_log}; then
          if grep --quiet --fixed-strings "$audio_report" ${sunshine_log}; then
            stream_state=open
            break
          fi
        fi
        if [ ! -e "/proc/$stream_process" ]; then
          echo "probe: moonlight ended (attempt $attempt)"
          break
        fi
        sleep 0.1
      done
      if [ "$stream_state" != open ]; then
        echo "probe: no video and audio stream opened by sunshine:"
        cat "$stream_log"
        grep --invert-match --fixed-strings "Debug:" ${sunshine_log}
        exit 1
      fi
      sleep 2
      kill -TERM "$stream_process"
      if ! wait "$stream_process"; then
        echo "probe: moonlight ended by signal"
      fi
      for attempt in $(seq 1 50); do
        if grep --quiet --fixed-strings "$ending_report" ${sunshine_log}; then
          exit 0
        fi
        echo "probe: stream still open (attempt $attempt)"
        sleep 0.1
      done
      echo "probe: stream not ended by sunshine"
      exit 1
    '';
  };
  program_invocation = program: process.invocation (getExe program) [ ];
  host_text = "sunshine serving, sound socket of alice set";
  pairing_text = "moonlight paired through pin";
  stream_text = "video and audio stream of alice opened and ended";
  probe_steps = [
    (retried_step "host" (program_invocation host_program) [ ])
    (successor_step "host_report" (report_text host_text) [ "host" ])
    (successor_step "pairing" (program_invocation pairing_program) [
      "host_report"
    ])
    (successor_step "pairing_report" (report_text pairing_text) [ "pairing" ])
    (successor_step "stream" (program_invocation stream_program) [
      "pairing_report"
    ])
    (successor_step "stream_report" (report_text stream_text) [ "stream" ])
  ];
  session_log = "/home/alice/session.log";
  session_command = concatStringsSep " " [
    "env LIBGL_ALWAYS_SOFTWARE=1"
    "${hyprland}/bin/Hyprland"
    "> ${session_log} 2>&1"
  ];
  alice_grant = permission.grant resources.graphics [ "use" ] {
    condition = condition.presence;
  };
  stream_flavor = recursiveUpdate machine_run.console_flavor {
    hardware.graphics.virtio.adapter = "mesa";
    audio.server.adapter = "pipewire";
    session = {
      login.adapter = "elogind";
      account_services.adapter = "turnstile";
    };
    network.remote.desktop.adapter = "sunshine";
    services = {
      message_bus.adapter = "dbus";
      programs.stream_probe = {
        adapter = "plan";
        output = "console";
        steps = probe_steps;
        handoff = rest_invocation;
        rescue = rest_invocation;
      };
    };
    security = {
      authentication.stack.adapter = "linux_pam";
      authorization = {
        adapter = "polkit";
        accounts.alice.grants = [ alice_grant ];
        service_identities.sunshine.acknowledgement =
          permission.acknowledgement.machine_authority;
      };
      realtime_priority.adapter = "rtkit";
    };
    display.manager = {
      adapter = "greetd";
      automatic_login = {
        account = "alice";
        session = {
          desktop_entry = "hyprland.desktop";
          command = session_command;
        };
      };
    };
  };
  machine = platform.machine {
    system = recursiveUpdate machine_run.system {
      users.accounts.alice = { };
    };
    flavors = {
      default_flavor = "desktop";
      desktop = stream_flavor;
    };
    preferences.alice.session.audio.adapter = "pipewire";
  };
in
machine_run.gate {
  name = "remote_stream";
  inherit machine;
  boot_source = "kernel";
  report_tag = "remote_stream";
  success_report = "probe: ${stream_text}";
  memory = "2048";
  display_arguments = "-vga none -device virtio-vga";
  error_reports = [
    "error: check_children"
    "error: authentication error"
    "unable to start greeter"
  ];
  error_commands = session_output_commands "remote_stream" session_log;
}
