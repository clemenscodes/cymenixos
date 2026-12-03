{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node_path = "flavors/network/tunnels";
  wg_quick = cymenixos.tree.nodes.${node_path}.adapters.wg_quick;
  peer = {
    public_key = "peerkey";
    allowed_addresses = [ "0.0.0.0/0" ];
  };
  minimal_settings.private_key_file = "/run/secrets/wg0";
  filled_settings = filling {
    type = wg_quick.settings;
    value = minimal_settings // {
      peers = [
        (
          peer
          // {
            keepalive_seconds = 25;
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
  implementation = wg_quick.implementation {
    node = {
      interface_name = "wg0";
      addresses = [ "10.0.0.2/32" ];
      routes = [
        {
          destination = "10.1.0.0/16";
          metric = 50;
        }
      ];
    };
    settings = filled_settings;
    dependencies = { };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = receiver_contribution "flavors.base.hierarchy";
  service = head (receiver_contribution "flavors.startup.init").services;
  file = head hierarchy.configuration_files;
in
[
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
    name = "a wg_quick contributes to the init and to the hierarchy";
    outcome = map receiver_name implementation.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.base.hierarchy"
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
    name = "a wg_quick keeps the configuration of its tunnel private";
    outcome = {
      inherit (file) path mode;
      program_presence = map (
        program: match ".+-wireguard-tools-[0-9.]+" "${program}" != null
      ) hierarchy.programs;
    };
    expectation = {
      path = "/etc/wireguard/wg0.conf";
      mode = "0600";
      program_presence = [ true ];
    };
  }
  {
    name = "a peer keeps no alive packet, no preshared key and no endpoint by default";
    outcome = {
      inherit (filled_peer) keepalive_seconds endpoint preshared_key_file;
    };
    expectation = {
      keepalive_seconds = 0;
      endpoint = null;
      preshared_key_file = null;
    };
  }
  {
    name = "an endpoint refreshes its address every 180 seconds by default";
    outcome = (head filled_settings.peers).endpoint.intervals;
    expectation = {
      refresh = 180;
      retry = 20;
    };
  }
  {
    name = "a wg_quick names the file of its private key, never the key";
    outcome = settings_errors { private_key = "secret"; };
    expectation = [
      "field_excess"
      "field_absence"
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
]
