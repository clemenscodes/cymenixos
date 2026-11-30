{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    foldl'
    hashString
    head
    ;
  inherit (packages)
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
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core) process;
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
    optional (
      peer.keepalive_seconds != 0
    ) "PersistentKeepalive = ${toString peer.keepalive_seconds}";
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
  pin_call = retry_seconds: peer: ''
    if ! ${pin_name peer}; then
      interval=${toString retry_seconds}
    fi
  '';
  smallest_value =
    fallback: values:
    if values == [ ] then fallback else foldl' min (head values) values;
  refresh_interval = peer: peer.endpoint.intervals.refresh;
  inherit (structure) field list_field;
  intervals_structure = structure "wg_quick intervals" {
    refresh = field type.integer { default = 180; };
    retry = field type.integer { default = 20; };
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
    keepalive_seconds = field type.integer { default = 0; };
    endpoint = field (type.option endpoint_structure) { default = null; };
  };
  retry_interval = peer: peer.endpoint.intervals.retry;
in
adapter {
  port = ports.flavors.network.tunnels;
  name = "wg_quick";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
  ];
  settings = structure "wg_quick" {
    routing_table = field type.text { default = "off"; };
    private_key_file = field type.text { };
    peers = list_field peer_structure;
  };
  implementation =
    {
      node,
      settings,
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
      interface_lines = concatStringsSep "\n" (map address_line addresses);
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
      refresh_seconds = smallest_value 180 (map refresh_interval pinned_peers);
      retry_seconds = smallest_value 20 (map retry_interval pinned_peers);
      pin_functions = concatStringsSep "\n" (map pin_function pinned_peers);
      pin_call_lines = map (pin_call retry_seconds) pinned_peers;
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
          bring_down_tunnel() {
            wg-quick down "${configuration_path}"
            exit 0
          }
          ${pin_functions}
          trap bring_down_tunnel TERM INT
          wg-quick up "${configuration_path}"
          while true; do
            interval=${toString refresh_seconds}
            ${pin_calls}
            sleep "$interval" &
            wait "$!"
          done
        '';
      };
    in
    {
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
      ];
    };
}
