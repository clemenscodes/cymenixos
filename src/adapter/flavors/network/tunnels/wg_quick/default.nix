{ cymenixos, ... }:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    dirOf
    filter
    foldl'
    hashString
    head
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    bash
    coreutils
    dnsutils
    gnugrep
    iproute2
    lib
    wireguard-tools
    writeShellApplication
    writeText
    ;
  inherit (lib) min optional;
  wg = "${wireguard-tools}/bin/wg";
  ip_program = "${iproute2}/bin/ip";
  route_line =
    route:
    let
      metric = toString route.metric;
      replacement = "${ip_program} route replace ${route.destination}";
    in
    "PostUp = ${replacement} dev %i metric ${metric}";
  keepalive_lines =
    peer:
    let
      inherit (peer.keepalive) interval;
    in
    optional (interval != null)
      "PersistentKeepalive = ${toString (interval.milliseconds / 1000)}";
  peer_line =
    peer:
    concatStringsSep "\n" (
      [
        "[Peer]"
        "PublicKey = ${peer.public_key}"
        "AllowedIPs = ${concatStringsSep ", " peer.allowed_addresses}"
      ]
      ++ keepalive_lines peer
    );
  preshared_lines =
    peer:
    let
      inherit (peer) preshared_key_file;
      peer_setting = "${wg} set %i peer ${peer.public_key}";
    in
    optional (
      preshared_key_file != null
    ) "PostUp = ${peer_setting} preshared-key ${preshared_key_file}";
  address_line = address: "Address = ${address}";
  endpoint_presence = peer: peer.endpoint != null;
  pin_name = peer: "pin_endpoint_${hashString "sha256" peer.public_key}";
  pin_call = retry_text: peer: ''
    if ! ${pin_name peer}; then
      interval=${retry_text}
    fi
  '';
  smallest_value =
    fallback: values:
    if values == [ ] then fallback else foldl' min (head values) values;
  refresh_interval = peer: peer.endpoint.intervals.refresh.milliseconds;
  seconds_text =
    milliseconds: cymenixos.process.seconds_text { inherit milliseconds; };
  inherit (structure) field list_field;
  inherit (cymenixos.process.structures) duration;
  refresh_default.milliseconds = 180000;
  retry_default.milliseconds = 20000;
  intervals_structure = structure "wg_quick intervals" {
    refresh = field duration { default = refresh_default; };
    retry = field duration { default = retry_default; };
  };
  keepalive_structure = structure "wg_quick keepalive" {
    interval = field (type.option duration) { default = null; };
  };
  endpoint_structure = structure "wg_quick endpoint" {
    name = field type.text { };
    port = field type.integer { };
    intervals = field intervals_structure { default = { }; };
  };
  peer_structure = structure "wg_quick peer" {
    public_key = field type.text { };
    preshared_key_file = field (type.option type.text) { default = null; };
    allowed_addresses = list_field type.text;
    keepalive = field keepalive_structure { default = { }; };
    endpoint = field (type.option endpoint_structure) { default = null; };
  };
  retry_interval = peer: peer.endpoint.intervals.retry.milliseconds;
  listen_structure = structure "wg_quick listen" {
    port = field (type.option type.integer) { default = null; };
  };
  option_line = value: key: optional (value != null) "${key} = ${toString value}";
  name_server_error = cymenixos.error.mismatch.type {
    path = [ "name_servers" ];
    expectation = "a resolution of names of the flavor, to which wg-quick hands them";
    finding = "name servers without a resolution of names";
  };
in
adapter {
  port = ports.flavors.network.tunnels;
  name = "wg_quick";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.flavors.network.protection.firewall
  ];
  settings = structure "wg_quick" {
    routing_table = field type.text { default = "off"; };
    private_key_file = field type.text { };
    peers = list_field peer_structure;
    listen = field listen_structure { default = { }; };
    firewall_mark = field (type.option type.integer) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (settings) peers private_key_file;
      inherit (node)
        addresses
        interface_name
        routes
        ;
      configuration_path = "/etc/wireguard/${interface_name}.conf";
      inherit (dependencies) name_resolution;
      listen_port = settings.listen.port;
      name_server_text = concatStringsSep ", " node.name_servers;
      interface_lines = concatStringsSep "\n" (
        map address_line addresses
        ++ option_line node.transmission_unit.maximum "MTU"
        ++ option_line listen_port "ListenPort"
        ++ option_line settings.firewall_mark "FwMark"
        ++ optional (node.name_servers != [ ]) "DNS = ${name_server_text}"
      );
      resolution_directories = optional (name_resolution != null) (
        dirOf name_resolution.record_program
      );
      path_line = directory: "PATH=\"$PATH:${directory}\"\n";
      resolution_path_text = concatStringsSep "" (
        map path_line resolution_directories
      );
      resolution_absence = node.name_servers != [ ] && name_resolution == null;
      listen_opening = {
        protocol = "user_datagram_protocol";
        port = listen_port;
      };
      firewall_contributions = optional (listen_port != null) (
        contribution ports.flavors.network.protection.firewall {
          openings = [ listen_opening ];
        }
      );
      preshared_entries = concatMap preshared_lines peers;
      post_up_entries = preshared_entries ++ map route_line routes;
      post_up_lines = concatStringsSep "\n" post_up_entries;
      peer_lines = concatStringsSep "\n\n" (map peer_line peers);
      configuration = writeText "${interface_name}.conf" ''
        [Interface]
        ${interface_lines}
        Table = ${settings.routing_table}
        PostUp = ${wg} set %i private-key ${private_key_file}
        ${post_up_lines}

        ${peer_lines}
      '';
      pinned_peers = filter endpoint_presence peers;
      pin_function =
        peer:
        let
          endpoint_port = toString peer.endpoint.port;
          name_lookup = "dig +short A ${peer.endpoint.name}";
          address_filter = "grep --extended-regexp --max-count=1 '^[0-9.]+$'";
          endpoint = "$address:${endpoint_port}";
          peer_selection = "${interface_name} peer ${peer.public_key}";
        in
        ''
          ${pin_name peer}() {
            if address="$(${name_lookup} | ${address_filter})"; then
              if wg set ${peer_selection} endpoint "${endpoint}"; then
                return 0
              fi
            fi
            return 1
          }
        '';
      refresh_milliseconds = smallest_value refresh_default.milliseconds (
        map refresh_interval pinned_peers
      );
      retry_milliseconds = smallest_value retry_default.milliseconds (
        map retry_interval pinned_peers
      );
      pin_functions = concatStringsSep "\n" (map pin_function pinned_peers);
      pin_call_lines = map (pin_call (seconds_text retry_milliseconds)) pinned_peers;
      pin_calls = concatStringsSep "\n" pin_call_lines;
      service_program = "tunnel-${interface_name}";
      service_path = "${service_script}/bin/${service_program}";
      service_script = writeShellApplication {
        name = service_program;
        runtimeInputs = [
          wireguard-tools
          iproute2
          dnsutils
          gnugrep
          coreutils
          bash
        ];
        text = ''
          ${resolution_path_text}bring_down_tunnel() {
            wg-quick down "${configuration_path}"
            exit 0
          }
          ${pin_functions}
          trap bring_down_tunnel TERM INT
          wg-quick up "${configuration_path}"
          while true; do
            interval=${seconds_text refresh_milliseconds}
            ${pin_calls}
            sleep "$interval" &
            wait "$!"
          done
        '';
      };
    in
    {
      errors = optional resolution_absence name_server_error;
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "tunnel_${interface_name}";
              log.name = "tunnel_${interface_name}";
              invocation = process.invocation service_path [ ];
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ wireguard-tools ];
          configuration_files = [
            {
              path = configuration_path;
              source = "${configuration}";
              mode = "0600";
            }
          ];
        })
      ]
      ++ firewall_contributions;
    };
}
