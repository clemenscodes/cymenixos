{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    dirOf
    head
    ;
  inherit (cymenixos)
    adapter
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
    writeShellApplication
    ;
  inherit (lib) optional optionals;
  inherit (structure) field list_field;
  inherit (process) invocation;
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
  local_network_line =
    access: if access then "mullvad lan set allow" else "mullvad lan set block";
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
  module_program = "${kmod}/bin/modprobe";
  directory_invocation = invocation directory_program directory_arguments;
  module_invocation = invocation module_program [ "tun" ];
  transition_invocations = [
    directory_invocation
    module_invocation
  ];
  device_marker = "/run/mullvad-vpn-device-present";
  device_publication_text =
    device_path:
    if device_path == null then
      ""
    else
      ''
        device_state=${device_directory}/device.json
        login_state=absence
        if [ -e "$device_state" ] && grep -q logged_in "$device_state"; then
          login_state=presence
        fi
        if [ -r "${device_path}" ] && [ "$login_state" = absence ]; then
          install -D --mode 0600 "${device_path}" ${device_directory}/device.json
          touch ${device_marker}
          echo "mullvad: the declared device was written"
        fi
      '';
  daemon_start =
    daemon_program: device_path:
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
      + device_publication_text device_path
      + ''
        exec ${daemon_program} -v --disable-stdout-timestamps
      '';
    };
  daemon_invocation =
    daemon_program: device_path:
    process.invocation
      "${daemon_start daemon_program device_path}/bin/mullvad-daemon-start"
      [ ];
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
          default = "automation";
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
      obfuscation_value =
        if obfuscation == null then "off" else obfuscation_values.${obfuscation};
      version_6_state = switch_state stated_tunnel.internet_protocol_version_6;
      resistance_state = switch_state quantum_resistance;
      defense_state = switch_state defense;
      tunnel_setting = "mullvad tunnel set";
    in
    [ "${tunnel_setting} ipv6 ${version_6_state}" ]
    ++ optional_line quantum_resistance "${tunnel_setting} quantum-resistant ${resistance_state}"
    ++ optional_line defense "${tunnel_setting} daita ${defense_state}"
    ++ [ "mullvad anti-censorship set mode ${obfuscation_value}" ];
  pause_text = cymenixos.process.seconds_text;
  connection_lines =
    automation: stated_reconnection:
    let
      reconnection_lines = [
        "mullvad disconnect"
        "sleep ${pause_text stated_reconnection.pause}"
      ];
      connect_lines = optionals (stated_reconnection != null) reconnection_lines ++ [
        "mullvad connect"
      ];
    in
    if automation then connect_lines else [ ];
  process_probe = cymenixos.linux.probe {
    name = "mullvad";
    expectation = "mullvad-daemon running";
    text = "pgrep --quiet --full mullvad-daemon";
  };
in
adapter {
  port = ports.flavors.network.virtual_private_network;
  name = "mullvad";
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  dependencies.realizations = {
    name_resolution = type.realizations "name_resolution" channels.name_resolution;
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "services"
    "root"
    "persistence"
    "secrets"
  ];
  required_realizations = [ "root" ];
  settings = structure "mullvad" {
    package = field type.derivation { default = cymenixos.packages.mullvad; };
    account_identifier = field cymenixos.secrets.structures.secret { };
    blocked_content = list_field content_kind;
    lockdown = field type.boolean { default = false; };
    relay = field relay { default = { }; };
    tunnel = field tunnel { default = { }; };
    reconnection = field (type.option reconnection) { default = null; };
    device = field (type.option cymenixos.secrets.structures.secret) {
      default = null;
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) package;
      daemon_program = "${package}/bin/mullvad-daemon";
      secret_reading =
        setting: name: source:
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "adapters"
            "mullvad"
            setting
          ];
          inherit name source;
        };
      account_reading =
        secret_reading "account_identifier" "mullvad/account_identifier"
          settings.account_identifier;
      device_readings = optional (settings.device != null) (
        secret_reading "device" "mullvad/device" settings.device
      );
      account_path = account_reading.path;
      device_path =
        if device_readings == [ ] then null else (head device_readings).path;
      secret_offers = map (reading: reading.offer) (
        [ account_reading ] ++ device_readings
      );
      secret_errors = concatMap (reading: reading.errors) (
        [ account_reading ] ++ device_readings
      );
      resolution_offers = dependencies.realizations.name_resolution;
      resolution_directory = offer: dirOf offer.value.resolvconf_program;
      stated_local_network_line = local_network_line node.local_network.access;
      lockdown_state = switch_state settings.lockdown;
      automatic_start = node.connection.automation;
      setting_lines = concatStringsSep "\n" (
        [
          "mullvad lockdown-mode set ${lockdown_state}"
          stated_local_network_line
          "mullvad auto-connect set ${switch_state automatic_start}"
          "mullvad dns set default ${blocking_options}"
        ]
        ++ relay_lines settings.relay
        ++ tunnel_lines settings.tunnel
        ++ connection_lines node.connection.automation settings.reconnection
      );
      early_firewall_invocation = invocation daemon_program [
        "--initialize-early-boot-firewall"
      ];
      start_invocations = optional settings.lockdown early_firewall_invocation;
      blocking_options = concatStringsSep " " (
        map blocking_option settings.blocked_content
      );
      resolution_directories = map resolution_directory resolution_offers;
      daemon_path = concatStringsSep ":" (
        [ "${iproute2}/bin" ] ++ resolution_directories
      );
      configuration_script = writeShellApplication {
        name = "mullvad-configuration";
        runtimeInputs = [ package ];
        text = setting_lines;
      };
      login_script = writeShellApplication {
        name = "mullvad-login";
        runtimeInputs = [
          package
          coreutils
          gnused
        ];
        text = ''
          account="$(cat "${account_path}")"
          current_account="$(mullvad account get | ${account_filter})"
          if [ "$current_account" != "$account" ]; then
            printf '%s\n' "$account" | mullvad account login
          fi
          if [ -e ${device_marker} ]; then
            mullvad tunnel set rotate-key
            rm ${device_marker}
          fi
        '';
      };
      configuration_program = "${configuration_script}/bin/mullvad-configuration";
      login_program = "${login_script}/bin/mullvad-login";
      setup_program = "${setup_script}/bin/mullvad-setup";
      setup_script = writeShellApplication {
        name = "mullvad-setup";
        runtimeInputs = [ coreutils ];
        text = ''
          until [ -S ${socket_path} ]; do
            sleep 0.1
          done
          for program in "${configuration_program}" "${login_program}"; do
            while ! "$program"; do
              sleep ${toString configuration_retry.seconds}
            done
          done
          exec sleep infinity
        '';
      };
      reconnection_absence = settings.reconnection == null;
    in
    {
      errors =
        optional (!(automatic_start || reconnection_absence)) reconnection_error
        ++ secret_errors;
      interface.realization = {
        probes = [ { probes = [ process_probe ]; } ];
        secrets = [ { secrets = secret_offers; } ];
        services = [
          {
            services = [
              {
                name = "mullvad_daemon";
                log.name = "mullvad_daemon";
                invocation = daemon_invocation daemon_program device_path // {
                  environment.PATH = daemon_path;
                };
              }
              {
                name = "mullvad_setup";
                log.name = "mullvad_setup";
                invocation = process.invocation setup_program [ ];
              }
            ];
          }
        ];
        root = [
          {
            programs = [ package ];
            privileged_programs = [
              {
                path = "/usr/bin/mullvad-exclude";
                source = "${package}/bin/mullvad-exclude";
              }
            ];
            phases = {
              start = start_invocations;
              transition = transition_invocations;
            };
          }
        ];
        persistence = [
          {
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
          }
        ];
      };
    };
}
