{ cymenixos, fixture }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    head
    isString
    match
    split
    ;
  inherit (cymenixos) filling type;
  node_path = "flavors/network/tunnels";
  wg_quick = cymenixos.tree.nodes.${node_path}.adapters.wg_quick;
  peer = {
    public_key = "peerkey";
    allowed_addresses = [ "0.0.0.0/0" ];
  };
  minimal_settings.private_key = fixture.secret;
  filled_settings = filling {
    type = wg_quick.settings;
    value = minimal_settings // {
      peers = [
        (
          peer
          // {
            keepalive_interval.milliseconds = 25000;
            endpoint = {
              name = "vpn.example.org";
              port = 51820;
            };
          }
        )
      ];
    };
  };
  filled_peer =
    head
      (filling {
        type = wg_quick.settings;
        value = minimal_settings // {
          peers = [ peer ];
        };
      }).peers;
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = wg_quick.settings;
        inherit value;
      }
    );
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  wg_quick_text = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  text_outcome =
    node_settings: adapter_settings: name_resolution:
    wg_quick_text.implementation {
      node =
        filling {
          type = cymenixos.tree.nodes.${node_path}.port.settings;
          value = {
            interface_name = "wg0";
            addresses = [ "10.0.0.2/32" ];
          };
        }
        // node_settings;
      settings = filling {
        type = wg_quick.settings;
        value = minimal_settings // adapter_settings;
      };
      dependencies.realizations = { inherit name_resolution; };
      dependencies.secrets = fixture.secret_publications;
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  interface_lines =
    node_settings: adapter_settings:
    let
      outcome = text_outcome node_settings adapter_settings [
        { value.resolvconf_program = "/nix/store/hash-openresolv/bin/resolvconf"; }
      ];
      outcome_root_work = head outcome.interface.realization.root;
      inherit (head outcome_root_work.configuration_files) source;
      lines = filter isString (split "\n" source);
      key_pattern = "(MTU|ListenPort|FwMark|DNS|PersistentKeepalive) = .*";
      key_presence = line: match key_pattern line != null;
    in
    filter key_presence lines;
  implementation = wg_quick.implementation {
    node = {
      interface_name = "wg0";
      addresses = [ "10.0.0.2/32" ];
      transmission_unit.maximum = null;
      name_servers = [ ];
      routes = [
        {
          destination = "10.1.0.0/16";
          metric = 50;
        }
      ];
    };
    settings = filled_settings;
    dependencies.realizations.name_resolution = [ ];
    dependencies.secrets = fixture.secret_publications;
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  inherit (implementation.interface) realization;
  offer_presence = channel: realization.${channel} != [ ];
  root_work = head realization.root;
  service = head (head realization.services).services;
  file = head root_work.configuration_files;
in
[
  {
    name =
      "the private key and every preshared key are secrets of the tunnel, and the "
      + "configuration reads them where they are written";
    outcome =
      let
        outcome = text_outcome { } {
          peers = [
            {
              public_key = "peer-key";
              preshared_key = fixture.secret;
              allowed_addresses = [ "10.0.0.0/24" ];
            }
          ];
        } [ ];
        inherit (head (head outcome.interface.realization.root).configuration_files)
          source
          ;
        infix = text: cymenixos.packages.lib.hasInfix text source;
      in
      {
        inherit (head outcome.interface.realization.secrets) secrets;
        private = infix "private-key /run/secrets/tunnels/wg0/private_key";
        preshared = infix "preshared-key /run/secrets/tunnels/wg0/peers/0/preshared_key";
      };
    expectation = {
      secrets = [
        {
          name = "tunnels/wg0/private_key";
          source = "${fixture.secret}";
          owner = null;
        }
        {
          name = "tunnels/wg0/peers/0/preshared_key";
          source = "${fixture.secret}";
          owner = null;
        }
      ];
      private = true;
      preshared = true;
    };
  }
  {
    name = "a wg_quick routes nothing by default";
    outcome = filled_settings.routing_table;
    expectation = "off";
  }
  {
    name = "a wg_quick with a routing table conforms";
    outcome = settings_errors (minimal_settings // { routing_table = "auto"; });
    expectation = [ ];
  }
  {
    name = "a routing table that is a number is no text";
    outcome = settings_errors (minimal_settings // { routing_table = 1; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a wg_quick offers its realization in the channels probes, root, secrets and services";
    outcome = filter offer_presence (attrNames realization);
    expectation = [
      "probes"
      "root"
      "secrets"
      "services"
    ];
  }
  {
    name = "a wg_quick runs a service named for the interface of its tunnel";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      inherit (service.invocation) arguments;
    };
    expectation = {
      name = "tunnel_wg0";
      program = "tunnel-wg0";
      arguments = [ ];
    };
  }
  {
    name = "a wg_quick retains the configuration of its tunnel private";
    outcome = {
      inherit (file) path mode;
      program_presence = map (
        program: match ".+-wireguard-tools-[0-9.]+" "${program}" != null
      ) root_work.programs;
    };
    expectation = {
      path = "/etc/wireguard/wg0.conf";
      mode = "0600";
      program_presence = [ true ];
    };
  }
  {
    name = "a peer retains no alive packet, no preshared key and no endpoint by default";
    outcome = {
      inherit (filled_peer) keepalive_interval endpoint preshared_key;
    };
    expectation = {
      keepalive_interval = null;
      endpoint = null;
      preshared_key = null;
    };
  }
  {
    name = "an endpoint refreshes its address every 180 seconds by default";
    outcome = (head filled_settings.peers).endpoint.intervals;
    expectation = {
      refresh.milliseconds = 180000;
      retry.milliseconds = 20000;
    };
  }
  {
    name = "a wg_quick without its private key misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a private key that no adapter of the secrets claims is an error at its setting";
    outcome =
      map (stated_error: stated_error.path)
        (text_outcome { } { private_key = fixture.unclaimed_secret; } [ ]).errors;
    expectation = [
      [
        "adapters"
        "wg_quick"
        "private_key"
      ]
    ];
  }
  {
    name = "an endpoint of a peer without its port misses a field";
    outcome = settings_errors (
      minimal_settings
      // {
        peers = [ (peer // { endpoint.name = "vpn.example.org"; }) ];
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a wg_quick states no MTU, no port, no mark and no name server by default";
    outcome = interface_lines { } { };
    expectation = [ ];
  }
  {
    name = "a declared MTU, port, mark and name servers reach the configuration";
    outcome =
      interface_lines
        {
          transmission_unit.maximum = 1380;
          name_servers = [
            "10.0.0.1"
            "fd00::1"
          ];
        }
        {
          listening_port = 51820;
          firewall_mark = 51820;
        };
    expectation = [
      "MTU = 1380"
      "ListenPort = 51820"
      "FwMark = 51820"
      "DNS = 10.0.0.1, fd00::1"
    ];
  }
  {
    name = "a peer retains no alive packet by default and sends one at its declared interval";
    outcome = map (stated_peer: interface_lines { } { peers = [ stated_peer ]; }) [
      peer
      (peer // { keepalive_interval.milliseconds = 25000; })
    ];
    expectation = [
      [ ]
      [ "PersistentKeepalive = 25" ]
    ];
  }
  {
    name = "a port to listen on opens the firewall for UDP";
    outcome =
      (text_outcome { } { listening_port = 51820; } [ ])
      .interface.realization.firewall;
    expectation = [
      {
        openings = [
          {
            protocol = "user_datagram_protocol";
            port = 51820;
          }
        ];
      }
    ];
  }
  {
    name = "name servers without a resolution of names are an error";
    outcome =
      map cymenixos.error.description
        (text_outcome { name_servers = [ "10.0.0.1" ]; } { } [ ]).errors;
    expectation = [
      (
        "name_servers: expected a resolution of names of the flavor, to which wg-quick "
        + "hands them, found name servers without a resolution of names"
      )
    ];
  }
]
