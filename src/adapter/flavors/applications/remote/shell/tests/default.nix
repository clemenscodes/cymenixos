{ cymenixos, fixture }:
let
  inherit (cymenixos.tree.ports.flavors.applications) keys;
  inherit (cymenixos) cost type;
  shell = import ../. { inherit cymenixos; };
  settings_errors =
    value:
    let
      stated_errors = type.errors {
        type = shell.settings;
        inherit value;
      };
      variant = stated_error: stated_error.variant;
    in
    map variant stated_errors;
  marker_name = marker: marker.name;
  server.address = "192.0.2.1";
  host_errors = host: settings_errors { hosts = { inherit host; }; };
in
[
  {
    name = "the remote shell of an account belongs to an account";
    outcome = map marker_name shell.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the remote shell costs an activation";
    outcome = shell.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the remote shell";
    outcome = shell.adapters.name;
    expectation = "list";
  }
  {
    name = "every remote shell is one of a list of adapters";
    outcome = shell.adapters.name;
    expectation = "list";
  }
  {
    name = "the remote shell knows no host by default";
    outcome = shell.settings.fields.hosts.default;
    expectation = { };
  }
  {
    name = "a host states its address";
    outcome = host_errors server;
    expectation = [ ];
  }
  {
    name = "a host without its address misses a field";
    outcome = host_errors { account = "alice"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a host states its account, the alias of its key and its identity";
    outcome = host_errors (
      server
      // {
        account = "alice";
        key_alias = "server";
        identity = {
          key = fixture.secret;
          exclusivity = true;
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "the exclusivity of an identity is a boolean, never a text";
    outcome = host_errors (server // { identity.exclusivity = "preference"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a fallback of a host without its condition misses a field";
    outcome = host_errors (server // { fallback.address = "10.0.0.1"; });
    expectation = [ "field_absence" ];
  }
  {
    name = "the hosts are a map by their names, never a list";
    outcome = settings_errors { hosts = [ server ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a host refuses the user of the program in place of its account";
    outcome = host_errors (server // { user = "alice"; });
    expectation = [ "field_excess" ];
  }
  {
    name = "a host forwards a socket here to a socket on the host";
    outcome = host_errors (
      server
      // {
        forwardings.remote_sockets = [
          {
            host_socket = "/run/user/1000/gnupg/d.remote/S.gpg-agent";
            local_socket = "/run/user/1000/gnupg/S.gpg-agent.extra";
          }
        ];
      }
    );
    expectation = [ ];
  }
  {
    name = "a forwarding without the socket here misses a field";
    outcome = host_errors (
      server
      // {
        forwardings.remote_sockets = [
          { host_socket = "/run/user/1000/gnupg/d.remote/S.gpg-agent"; }
        ];
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "the remote shell states no defaults by default";
    outcome = shell.settings.fields.defaults.default;
    expectation = { };
  }
  {
    name = "the remote shell starts no agent of its own, which the agent of the keys is";
    outcome = settings_errors { agent.key_lifetime.milliseconds = 3600000; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a host states its port, its jump, its interval of keepalive and its agent forwarding";
    outcome = host_errors (
      server
      // {
        port = 2222;
        jump = "gateway";
        keepalive_interval.milliseconds = 30000;
        forwardings.agent = true;
      }
    );
    expectation = [ ];
  }
  {
    name = "the defaults refuse an address, which only a host states";
    outcome = settings_errors { defaults.address = "192.0.2.1"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a host forwards the agent and the card of the keys of the account";
    outcome = host_errors (
      server
      // {
        forwardings.keys = {
          agent = true;
          card = false;
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "the forwarding of the keys is a boolean, never a text";
    outcome = host_errors (server // { forwardings.keys.agent = "presence"; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the remote shell reads every agent and every card of the keys of the flavor";
    outcome = {
      agents = shell.dependencies.keys.agents == type.map (type.adapter keys.agent);
      cards = shell.dependencies.keys.cards == type.map (type.adapter keys.card);
    };
    expectation = {
      agents = true;
      cards = true;
    };
  }
]
