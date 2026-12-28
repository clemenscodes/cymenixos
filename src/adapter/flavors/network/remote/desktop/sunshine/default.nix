{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elem
    filter
    head
    length
    listToAttrs
    readFile
    ;
  inherit (cymenixos)
    adapter
    error
    permission
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    acl
    coreutils
    lib
    socat
    sunshine
    util-linux
    writeShellApplication
    writeText
    writeTextFile
    ;
  inherit (lib)
    concatStrings
    filterAttrs
    mapAttrsToList
    optional
    optionalString
    unique
    ;
  inherit (permission) resources;
  need =
    resource: action: mechanisms:
    permission.need {
      principal = permission.principal.service_account "sunshine";
      inherit resource mechanisms;
      actions = [ action ];
    };
  needs = [
    (need resources.graphics "capture" [
      "capability"
      "group"
    ])
    (need resources.input_devices "read" [
      "group"
      "device_rule"
    ])
    (need resources.input_device_creation "create" [
      "group"
      "device_rule"
    ])
    (need resources.network "listen" [ "firewall_opening" ])
    (need resources.audio "use" [ "file_access_control_list" ])
  ];
  sound_error = error.absence.mechanism {
    path = [ "login" ];
    resource_name = resources.audio.name;
    kind_name = resources.audio.kind.name;
    action_name = "use";
  };
  sound_protocol = "pulseaudio";
  protocol_error =
    audio: user:
    error.mismatch.type {
      path = [
        "audio"
        user
        "socket"
        "protocol"
      ];
      expectation = "a sound socket of ${sound_protocol}, which PULSE_SERVER names";
      finding = audio.${user}.socket.protocol;
    };
  state_directory = "/var/lib/sunshine";
  capability = "+sys_admin";
  daemon_arguments = [
    "--reuid=sunshine"
    "--regid=sunshine"
    "--init-groups"
    "--bounding-set=-all,${capability}"
    "--inh-caps=${capability}"
    "--ambient-caps=${capability}"
    "--"
    "${sunshine}/bin/sunshine"
    configuration_path
  ];
  setpriv_program = "${util-linux}/bin/setpriv";
  socket_line = user: interface: "${user} ${interface.socket.path}\n";
  sound_program =
    { account_program, socket_table }:
    writeShellApplication {
      name = "sunshine-sound";
      runtimeInputs = [
        acl
        coreutils
      ];
      text = ''
        account_name=$(${account_program})
        while [ -z "$account_name" ]; do
          sleep 1
          account_name=$(${account_program})
        done
        socket_path=""
        while read -r socket_account socket_entry; do
          if [ "$socket_account" = "$account_name" ]; then
            socket_path="$socket_entry"
          fi
        done < ${socket_table}
        if [ -n "$socket_path" ]; then
          account_identifier=$(id --user "$account_name")
          runtime_directory="${cymenixos.linux.paths.runtime_directory}/$account_identifier"
          sound_socket="$runtime_directory/$socket_path"
          socket_directory=$(dirname "$sound_socket")
          while [ ! -S "$sound_socket" ]; do
            sleep 1
          done
          grant_sound_access() {
            ${setpriv_program} --reuid "$account_name" --regid "$account_name" \
              --init-groups -- setfacl --physical --modify "$@"
          }
          grant_sound_access user:sunshine:x "$runtime_directory"
          grant_sound_access user:sunshine:x "$socket_directory"
          grant_sound_access user:sunshine:rw "$sound_socket"
          export PULSE_SERVER="unix:$sound_socket"
        fi
        "$@" &
        sunshine_process=$!
        end_sunshine() {
          if [ -e "/proc/$sunshine_process" ]; then
            kill "$sunshine_process"
            if ! wait "$sunshine_process"; then
              echo "sunshine-sound: sunshine stopped"
            fi
          fi
        }
        trap end_sunshine EXIT
        trap 'exit 0' TERM
        while [ -e "/proc/$sunshine_process" ]; do
          sleep 1
          if ! active_account=$(${account_program}); then
            echo "error: sunshine-sound: active account request failed, restarting" >&2
            exit 1
          fi
          if [ "$active_account" != "$account_name" ]; then
            echo "sunshine-sound: active account $active_account, restarting"
            exit 0
          fi
        done
        wait "$sunshine_process"
      '';
    };
  daemon_invocation =
    sound: graphics_variables:
    let
      program = "${sound_program sound}/bin/sunshine-sound";
      arguments = [ setpriv_program ] ++ daemon_arguments;
    in
    process.invocation program arguments
    // {
      environment = graphics_variables // {
        HOME = state_directory;
      };
    };
  root_record = offer: {
    inherit (offer) path;
    variables = offer.value.session_variables or [ ];
  };
  graphics_record = device: interface: {
    path = [
      "graphics"
      device
    ];
    variables = interface.session_variables;
  };
  region_code = region: region.language.code;
  install_program = "${coreutils}/bin/install";
  configuration_directory = "${state_directory}/.config/sunshine";
  configuration_path = "${configuration_directory}/sunshine.conf";
  owned_directories = [
    state_directory
    "${state_directory}/.config"
    configuration_directory
    "${configuration_directory}/credentials"
  ];
  directory_invocation =
    directory:
    process.invocation install_program [
      "--directory"
      "--owner=sunshine"
      "--group=sunshine"
      "--mode=0700"
      directory
    ];
  writability_invocation = process.invocation "${coreutils}/bin/chmod" [
    "--recursive"
    "u+w"
    state_directory
  ];
  state_invocations = map directory_invocation owned_directories ++ [
    writability_invocation
  ];
  pairing_settings = structure "sunshine pairing" {
    state = structure.field cymenixos.secrets.structures.secret { };
    certificate = structure.field cymenixos.secrets.structures.secret { };
    key = structure.field cymenixos.secrets.structures.secret { };
  };
  publication_invocation =
    source: target:
    process.invocation install_program [
      "-D"
      "--owner=sunshine"
      "--group=sunshine"
      "--mode=0600"
      source
      "${configuration_directory}/${target}"
    ];
  configuration_invocation =
    configuration: publication_invocation "${configuration}" "sunshine.conf";
  pairing_secrets = [
    {
      field = "state";
      name = "sunshine/state";
      target = "sunshine_state.json";
    }
    {
      field = "certificate";
      name = "sunshine/certificate";
      target = "credentials/cacert.pem";
    }
    {
      field = "key";
      name = "sunshine/key";
      target = "credentials/cakey.pem";
    }
  ];
  web_interface_settings = structure "sunshine web interface" {
    account = structure.field type.text { };
    password = structure.field cymenixos.secrets.structures.secret { };
  };
  password_name = "sunshine/web_interface_password";
  credential_program =
    password_path:
    writeShellApplication {
      name = "sunshine-credentials";
      runtimeInputs = [ coreutils ];
      text = ''
        configuration_file="$1"
        account="$2"
        password="$(cat ${password_path})"
        exec ${setpriv_program} --reuid=sunshine --regid=sunshine --init-groups -- \
          env HOME=${state_directory} ${sunshine}/bin/sunshine "$configuration_file" \
          --creds "$account" "$password"
      '';
    };
  credential_invocation =
    web_interface: password_path:
    process.invocation
      "${credential_program password_path}/bin/sunshine-credentials"
      [
        configuration_path
        web_interface.account
      ];
  listening_ports = {
    transmission_control_protocol = [
      47984
      47989
      47990
      48010
    ];
    user_datagram_protocol = [
      47998
      47999
      48000
      48002
      48010
    ];
  };
  opening = protocol: port: { inherit protocol port; };
  openings =
    map (opening "transmission_control_protocol") listening_ports.transmission_control_protocol
    ++ map (opening "user_datagram_protocol") listening_ports.user_datagram_protocol;
  device_rules = writeTextFile {
    name = "sunshine-udev-rules";
    destination = "/lib/udev/rules.d/60-sunshine.rules";
    text = readFile ./foreign_code/sunshine.rules;
  };
in
adapter {
  port = ports.flavors.network.remote.desktop;
  name = "sunshine";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "services"
    "authorization"
    "firewall"
    "devices"
    "early"
    "root"
    "secrets"
  ];
  required_realizations = [
    "authorization"
    "root"
  ];
  dependencies = {
    login = type.option (type.adapter ports.flavors.session.login);
    secrets = type.required_map (type.adapter ports.flavors.security.secrets);
    realizations.audio = type.realizations "audio" cymenixos.linux.structures.channels.audio;
    realizations.root = type.realizations "root" cymenixos.linux.structures.channels.root;
    graphics = type.map (type.adapter ports.flavors.hardware.graphics);
    region = type.map (type.adapter ports.flavors.region);
  };
  settings = structure "sunshine" {
    pairing = structure.field (type.option pairing_settings) { default = null; };
    web_interface = structure.field (type.option web_interface_settings) {
      default = null;
    };
    region = structure.field (type.option cymenixos.region.structures.exception) {
      default = { };
    };
  };
  implementation =
    {
      dependencies,
      settings,
      ...
    }:
    let
      inherit (dependencies) login;
      audio_entry = offer: {
        name = offer.entry_names.user;
        inherit (offer) value;
      };
      audio = listToAttrs (map audio_entry dependencies.realizations.audio);
      root_records = map root_record (dependencies.realizations.root or [ ]);
      root_variables = concatMap (record: record.variables) root_records;
      graphics_variable_absence = variable: !(elem variable root_variables);
      remaining_record =
        record:
        record // { variables = filter graphics_variable_absence record.variables; };
      graphics_records = map remaining_record (
        mapAttrsToList graphics_record dependencies.graphics
      );
      daemon_environment = cymenixos.linux.session_environment (
        root_records ++ graphics_records
      );
      regions = attrValues dependencies.region;
      region_codes = unique (map region_code regions);
      region_agreement = length region_codes == 1;
      region = if region_agreement then head regions else null;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = region;
        exception = settings.region;
        path = [ "region" ];
      };
      locale =
        if region_concern.value == null then null else region_code region_concern.value;
      configuration = writeText "sunshine.conf" (
        optionalString (locale != null) "locale = ${locale}\n"
      );
      presence = if login == null then null else login.presence;
      sound_presence = presence != null;
      account_program = if sound_presence then presence.account_program else "";
      protocol_presence = _: interface: interface.socket.protocol == sound_protocol;
      sound_audio = filterAttrs protocol_presence audio;
      foreign_presence = user: !(protocol_presence user audio.${user});
      foreign_users = filter foreign_presence (attrNames audio);
      protocol_errors = map (protocol_error audio) foreign_users;
      socket_lines = mapAttrsToList socket_line sound_audio;
      socket_table = writeText "sunshine-sound-sockets" (concatStrings socket_lines);
      secret_reading =
        path: name: source:
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "adapters"
            "sunshine"
          ]
          ++ path;
          inherit name source;
        };
      pairing_reading =
        entry:
        entry
        // {
          reading = secret_reading [
            "pairing"
            entry.field
          ] entry.name settings.pairing.${entry.field};
        };
      pairing_readings =
        if settings.pairing == null then [ ] else map pairing_reading pairing_secrets;
      password_readings = optional (settings.web_interface != null) (
        secret_reading [
          "web_interface"
          "password"
        ] password_name settings.web_interface.password
      );
      secret_readings =
        map (entry: entry.reading) pairing_readings ++ password_readings;
      secret_offers = map (reading: reading.offer) secret_readings;
      secret_errors = concatMap (reading: reading.errors) secret_readings;
      pairing_publication =
        entry: publication_invocation entry.reading.path entry.target;
      copy_invocations = map pairing_publication pairing_readings;
      credential_invocations = map (
        reading: credential_invocation settings.web_interface reading.path
      ) password_readings;
      sound = { inherit account_program socket_table; };
      sound_probe = cymenixos.linux.probe {
        name = "sunshine_sound";
        expectation = "sunshine running, sound socket of its session open";
        runtime_inputs = [ socat ];
        text = ''
          sunshine_process=$(pgrep --uid sunshine --oldest)
          sunshine_environment=$(tr '\0' '\n' < "/proc/$sunshine_process/environ")
          sound_line=$(grep "^PULSE_SERVER=unix:" <<< "$sunshine_environment")
          sound_socket=''${sound_line#PULSE_SERVER=unix:}
          while IFS= read -r session_variable; do
            variable_name=''${session_variable%%=*}
            if ! grep --quiet "^$variable_name=" <<< "$sunshine_environment"; then
              echo "probe: $variable_name missing for sunshine"
              exit 1
            fi
          done < /etc/environment
          setpriv --reuid=sunshine --regid=sunshine --init-groups \
            socat -u OPEN:/dev/null "UNIX-CONNECT:$sound_socket"
        '';
      };
      pairing_probe = cymenixos.linux.probe {
        name = "sunshine_pairing";
        expectation = "pairings of sunshine written";
        text = ''
          for target in ${
            concatStringsSep " " (map (entry: entry.target) pairing_readings)
          }; do
            record=$(stat --format "%U %a" "${configuration_directory}/$target")
            if [ "$record" != "sunshine 600" ]; then
              echo "probe: ${configuration_directory}/$target is $record"
              exit 1
            fi
          done
          certificate=${configuration_directory}/credentials/cacert.pem
          header="-----BEGIN CERTIFICATE-----"
          if ! grep --quiet --fixed-strings --line-regexp -- "$header" "$certificate"; then
            echo "probe: the certificate of sunshine contains no certificate"
            exit 1
          fi
        '';
      };
    in
    {
      errors =
        (if sound_presence then [ ] else [ sound_error ])
        ++ protocol_errors
        ++ daemon_environment.errors
        ++ region_concern.errors
        ++ secret_errors;
      interface.realization = {
        probes = [
          {
            probes = [ sound_probe ] ++ optional (pairing_readings != [ ]) pairing_probe;
          }
        ];
        secrets = [
          {
            secrets = secret_offers;
          }
        ];
        services = [
          {
            services = [
              {
                name = "sunshine";
                log.name = "sunshine";
                invocation = daemon_invocation sound daemon_environment.variables;
                dependencies = [ ports.flavors.session.login ];
              }
            ];
          }
        ];
        authorization = [ { inherit needs; } ];
        firewall = [
          {
            inherit openings;
          }
        ];
        devices = [
          {
            rules.derivations = [ device_rules ];
          }
        ];
        early = [
          {
            modules.start = [
              "uinput"
              "uhid"
            ];
          }
        ];
        root = [
          {
            groups = [ "uinput" ];
            service_accounts = [
              {
                name = "sunshine";
                home = state_directory;
                groups = [
                  "input"
                  "uinput"
                  "render"
                  "video"
                ];
              }
            ];
            phases.transition =
              state_invocations
              ++ [ (configuration_invocation configuration) ]
              ++ copy_invocations
              ++ credential_invocations;
          }
        ];
      };
    };
}
