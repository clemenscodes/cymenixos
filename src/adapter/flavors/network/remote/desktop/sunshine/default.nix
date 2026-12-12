{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    filter
    head
    length
    readFile
    ;
  inherit (cymenixos)
    adapter
    contribution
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
    unique
    ;
  inherit (permission) resources;
  need =
    resource: action: mechanisms:
    permission.need {
      principal = permission.principal.service_identity "sunshine";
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
  graphics_record = device: interface: {
    path = [
      "graphics"
      device
    ];
    variables = interface.session_variables;
  };
  region_code = region: region.language.code;
  state_arguments = [
    "--directory"
    "--owner=sunshine"
    "--group=sunshine"
    "--mode=0700"
    state_directory
  ];
  install_program = "${coreutils}/bin/install";
  state_invocation = process.invocation install_program state_arguments;
  state_step = process.step "remote_desktop_state" state_invocation {
    predecessors = [ "activation" ];
  };
  configuration_directory = "${state_directory}/.config/sunshine";
  state_files = structure "sunshine state" {
    state_file = structure.field type.text { };
    certificate_file = structure.field type.text { };
    key_file = structure.field type.text { };
  };
  placement_step =
    name: source: target:
    process.step "remote_desktop_${name}"
      (process.invocation install_program [
        "-D"
        "--owner=sunshine"
        "--group=sunshine"
        "--mode=0600"
        source
        "${configuration_directory}/${target}"
      ])
      {
        predecessors = [ state_step.name ];
      };
  configuration_steps =
    configuration:
    optional (configuration != null) (
      placement_step "configuration" "${configuration}" "sunshine.conf"
    );
  placement_steps =
    stated:
    if stated == null then
      [ ]
    else
      [
        (placement_step "state_file" stated.state_file "sunshine_state.json")
        (placement_step "certificate" stated.certificate_file "credentials/cacert.pem")
        (placement_step "key" stated.key_file "credentials/cakey.pem")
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
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authorization
    ports.flavors.network.protection.firewall
    ports.flavors.hardware.devices
    ports.flavors.startup.initramfs
    ports.flavors.base.hierarchy
  ];
  settings = structure "sunshine" {
    state = structure.field (type.option state_files) { default = null; };
  };
  implementation =
    {
      node,
      dependencies,
      settings,
      ...
    }:
    let
      inherit (dependencies) login audio;
      graphics_records = mapAttrsToList graphics_record dependencies.graphics;
      graphics_environment = cymenixos.linux.session_environment graphics_records;
      regions = attrValues dependencies.region;
      region_codes = unique (map region_code regions);
      region_agreement = length region_codes == 1;
      region = if region_agreement then head regions else null;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = region;
        exception = node.region;
        path = [ "region" ];
      };
      locale =
        if region_concern.value == null then null else region_code region_concern.value;
      configuration =
        if locale == null then
          null
        else
          writeText "sunshine.conf" "locale = ${locale}\n";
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
      sound = { inherit account_program socket_table; };
    in
    {
      errors =
        (if sound_presence then [ ] else [ sound_error ])
        ++ protocol_errors
        ++ graphics_environment.errors
        ++ region_concern.errors;
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "sunshine";
              log.name = "sunshine";
              invocation = daemon_invocation sound graphics_environment.variables;
              dependencies = [ ports.flavors.session.login ];
            }
          ];
        })
        (contribution ports.flavors.security.authorization { inherit needs; })
        (contribution ports.flavors.network.protection.firewall {
          inherit openings;
        })
        (contribution ports.flavors.hardware.devices {
          rules.derivations = [ device_rules ];
        })
        (contribution ports.flavors.startup.initramfs {
          modules.start = [
            "uinput"
            "uhid"
          ];
        })
        (contribution ports.flavors.base.hierarchy {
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
          steps.transition = [
            state_step
          ]
          ++ configuration_steps configuration
          ++ placement_steps settings.state;
        })
      ];
    };
}
