{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatStringsSep dirOf;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    gnugrep
    gnused
    iproute2
    kmod
    lib
    mullvad
    writeShellApplication
    ;
  inherit (lib) optional optionals;
  inherit (structure) field list_field;
  inherit (process) program_step;
  account_filter = "sed --quiet '/account:/s/.* //p'";
  content_options = {
    advertisements = "ads";
    trackers = "trackers";
    malware = "malware";
    gambling = "gambling";
    adult_content = "adult-content";
    social_media = "social-media";
  };
  content_kind = type.enumeration (attrNames content_options);
  local_network_lines = {
    access = "mullvad lan set allow";
    isolation = "mullvad lan set block";
  };
  blocking_option = kind: "--block-${content_options.${kind}}";
  device_directory = "/etc/mullvad-vpn";
  cache_directory = "/var/cache/mullvad-vpn";
  socket_path = "/var/run/mullvad-vpn";
  state_directories = [
    device_directory
    cache_directory
    "/var/log/mullvad-vpn"
  ];
  directory_arguments = [ "--parents" ] ++ state_directories;
  directory_program = "${coreutils}/bin/mkdir";
  activation_predecessors = [ "activation" ];
  module_program = "${kmod}/bin/modprobe";
  directory_step =
    program_step "mullvad_directories" directory_program directory_arguments
      activation_predecessors;
  module_step = program_step "mullvad_tunnel_module" module_program [
    "tun"
  ] activation_predecessors;
  transition_steps = [
    directory_step
    module_step
  ];
  daemon_program = "${mullvad}/bin/mullvad-daemon";
  device_marker = "/run/mullvad-vpn-device-placed";
  device_placement_text =
    device_file:
    if device_file == null then
      ""
    else
      ''
        device_state=${device_directory}/device.json
        login_state=absence
        if [ -e "$device_state" ] && grep -q logged_in "$device_state"; then
          login_state=presence
        fi
        if [ -r "${device_file}" ] && [ "$login_state" = absence ]; then
          install -D --mode 0600 "${device_file}" ${device_directory}/device.json
          touch ${device_marker}
          echo "mullvad: the declared device was placed"
        fi
      '';
  daemon_start =
    device_file:
    writeShellApplication {
      name = "mullvad-daemon-start";
      runtimeInputs = [
        iproute2
        coreutils
        gnugrep
      ];
      text = ''
        until [ -n "$(ip route show default)" ] || [ -n "$(ip -6 route show default)" ]; do
          sleep 0.5
        done
      ''
      + device_placement_text device_file
      + ''
        exec ${daemon_program} -v --disable-stdout-timestamps
      '';
    };
  daemon_invocation =
    device_file:
    process.invocation "${daemon_start device_file}/bin/mullvad-daemon-start" [ ];
  configuration_retry.seconds = 5;
  reconnection_error = cymenixos.error.mismatch.type {
    path = [
      "adapters"
      "mullvad"
      "reconnection"
    ];
    expectation = "a reconnection beside an automatic start, the only start that connects";
    finding = "a reconnection beside a manual start, which never connects";
  };
  location = structure "mullvad relay location" {
    country = field type.text { };
    city = field (type.option type.text) { default = null; };
    host = field (type.option type.text) { default = null; };
  };
  multihop = structure "mullvad multihop" {
    entry = field location { };
  };
  relay = structure "mullvad relay" {
    location = field (type.option location) { default = null; };
    providers = field (type.option (type.list type.text)) { default = null; };
    ownership =
      field (type.option (type.enumeration (attrNames ownership_values)))
        {
          default = null;
        };
    multihop = field (type.option multihop) { default = null; };
  };
  ownership_values = {
    possession = "owned";
    rental = "rented";
  };
  obfuscation_values = {
    automation = "auto";
    absence = "off";
    wireguard_port = "wireguard-port";
    transmission_control_encapsulation = "udp2tcp";
    shadowsocks = "shadowsocks";
    quic = "quic";
    lightweight_wireguard_obfuscation = "lwo";
  };
  tunnel = structure "mullvad tunnel" {
    internet_protocol_version_6 = field type.boolean { default = true; };
    quantum_resistance = field (type.option type.boolean) { default = null; };
    traffic_analysis_defense = field (type.option type.boolean) {
      default = null;
    };
    obfuscation =
      field (type.option (type.enumeration (attrNames obfuscation_values)))
        {
          default = null;
        };
  };
  reconnection = structure "mullvad reconnection" {
    pause = field duration { default.milliseconds = 100; };
  };
  inherit (cymenixos.process.structures) duration;
  switch_state = state: if state then "on" else "off";
  location_text =
    stated_location:
    concatStringsSep " " (
      [ stated_location.country ]
      ++ optional (stated_location.city != null) stated_location.city
      ++ optional (stated_location.host != null) stated_location.host
    );
  optional_line = value: line: optional (value != null) line;
  relay_lines =
    stated_relay:
    let
      inherit (stated_relay) ownership providers;
      stated_location = stated_relay.location;
      stated_multihop = stated_relay.multihop;
      provider_text = concatStringsSep " " providers;
      ownership_value = ownership_values.${ownership};
      entry_text = location_text stated_multihop.entry;
    in
    optional_line stated_location "mullvad relay set location ${location_text stated_location}"
    ++ optional_line providers "mullvad relay set provider ${provider_text}"
    ++ optional_line ownership "mullvad relay set ownership ${ownership_value}"
    ++ optional_line stated_multihop "mullvad relay set multihop on"
    ++ optional_line stated_multihop "mullvad relay set entry location ${entry_text}";
  tunnel_lines =
    stated_tunnel:
    let
      inherit (stated_tunnel) obfuscation quantum_resistance;
      defense = stated_tunnel.traffic_analysis_defense;
      obfuscation_value = obfuscation_values.${obfuscation};
      version_6_state = switch_state stated_tunnel.internet_protocol_version_6;
      resistance_state = switch_state quantum_resistance;
      defense_state = switch_state defense;
      tunnel_setting = "mullvad tunnel set";
    in
    [ "${tunnel_setting} ipv6 ${version_6_state}" ]
    ++ optional_line quantum_resistance "${tunnel_setting} quantum-resistant ${resistance_state}"
    ++ optional_line defense "${tunnel_setting} daita ${defense_state}"
    ++ optional_line obfuscation "mullvad anti-censorship set mode ${obfuscation_value}";
  pause_text = cymenixos.process.seconds_text;
  connection_lines =
    start: stated_reconnection:
    let
      reconnection_lines = [
        "mullvad disconnect"
        "sleep ${pause_text stated_reconnection.pause}"
      ];
      connect_lines = optionals (stated_reconnection != null) reconnection_lines ++ [
        "mullvad connect"
      ];
    in
    if start == "automatic" then connect_lines else [ ];
in
adapter {
  port = ports.flavors.network.virtual_private_network;
  name = "mullvad";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.system.storage.persistence
  ];
  settings = structure "mullvad" {
    blocked_content = list_field content_kind;
    lockdown = field type.boolean { default = false; };
    relay = field relay { default = { }; };
    tunnel = field tunnel { default = { }; };
    reconnection = field (type.option reconnection) { default = null; };
    device_file = field (type.option type.text) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies) name_resolution;
      local_network_line = local_network_lines.${node.local_network};
      lockdown_state = switch_state settings.lockdown;
      automatic_start = node.connection.start == "automatic";
      setting_lines = concatStringsSep "\n" (
        relay_lines settings.relay
        ++ tunnel_lines settings.tunnel
        ++ [
          local_network_line
          "mullvad dns set default ${blocking_options}"
        ]
        ++ connection_lines node.connection.start settings.reconnection
      );
      early_firewall_step = program_step "mullvad_early_firewall" daemon_program [
        "--initialize-early-boot-firewall"
      ] activation_predecessors;
      start_steps = optional settings.lockdown early_firewall_step;
      blocking_options = concatStringsSep " " (
        map blocking_option settings.blocked_content
      );
      resolution_directories = optional (name_resolution != null) (
        dirOf name_resolution.record_program
      );
      daemon_path = concatStringsSep ":" (
        [ "${iproute2}/bin" ] ++ resolution_directories
      );
      configuration_script = writeShellApplication {
        name = "mullvad-configuration";
        runtimeInputs = [
          mullvad
          coreutils
          gnused
        ];
        text = ''
          account="$(cat "${node.account_file}")"
          current_account="$(mullvad account get | ${account_filter})"
          if [ "$current_account" != "$account" ]; then
            printf '%s\n' "$account" | mullvad account login
          fi
          if [ -e ${device_marker} ]; then
            mullvad tunnel set rotate-key
            rm ${device_marker}
          fi
          mullvad auto-connect set ${switch_state automatic_start}
          mullvad lockdown-mode set ${lockdown_state}
          ${setting_lines}
        '';
      };
      configuration_program = "${configuration_script}/bin/mullvad-configuration";
      setup_program = "${setup_script}/bin/mullvad-setup";
      setup_script = writeShellApplication {
        name = "mullvad-setup";
        runtimeInputs = [
          mullvad
          coreutils
        ];
        text = ''
          until [ -S ${socket_path} ]; do
            sleep 0.1
          done
          while ! "${configuration_program}"; do
            sleep ${toString configuration_retry.seconds}
          done
          exec sleep infinity
        '';
      };
      reconnection_absence = settings.reconnection == null;
    in
    {
      errors = optional (
        !(automatic_start || reconnection_absence)
      ) reconnection_error;
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "mullvad_daemon";
              log.name = "mullvad_daemon";
              invocation = daemon_invocation settings.device_file // {
                environment.PATH = daemon_path;
              };
            }
            {
              name = "mullvad_setup";
              log.name = "mullvad_setup";
              invocation = process.invocation setup_program [ ];
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ mullvad ];
          privileged_programs = [
            {
              path = "/usr/bin/mullvad-exclude";
              source = "${mullvad}/bin/mullvad-exclude";
            }
          ];
          steps.transition = transition_steps;
          steps.start = start_steps;
        })
        (contribution ports.system.storage.persistence {
          directories = [
            {
              path = device_directory;
              mode = "0700";
            }
            {
              path = cache_directory;
              mode = "0755";
            }
          ];
        })
      ];
    };
}
