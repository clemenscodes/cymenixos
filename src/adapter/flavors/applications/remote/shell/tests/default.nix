{ cymenixos }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) cost presence type;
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
    name = "the remote shell of a person belongs to an account";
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
    outcome = shell.presence;
    expectation = presence.option;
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
          file = "~/.ssh/id_ed25519";
          offering = "exclusivity";
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "an identity offers itself as an inclusion or as an exclusivity";
    outcome = host_errors (server // { identity.offering = "preference"; });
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
        forwardings.remote = [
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
        forwardings.remote = [
          { host_socket = "/run/user/1000/gnupg/d.remote/S.gpg-agent"; }
        ];
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "the remote shell starts no agent and states no defaults by default";
    outcome = {
      agent = shell.settings.fields.agent.default;
      defaults = shell.settings.fields.defaults.default;
    };
    expectation = {
      agent = null;
      defaults = { };
    };
  }
  {
    name = "a host states its port, its jump, its keep alive and its agent forwarding";
    outcome = host_errors (
      server
      // {
        port = 2222;
        jump = "gateway";
        keep_alive.interval.milliseconds = 30000;
        forwardings.agent = "presence";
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
    name = "the agent keeps its keys for a duration";
    outcome = settings_errors { agent.key_lifetime.milliseconds = 3600000; };
    expectation = [ ];
  }
  {
    name = "a host forwards the agent and the card of the keys of the person";
    outcome = host_errors (
      server
      // {
        forwardings.keys = {
          agent = "presence";
          card = "absence";
        };
      }
    );
    expectation = [ ];
  }
  {
    name = "the forwarding of the keys is a presence, never a boolean";
    outcome = host_errors (server // { forwardings.keys.agent = true; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the remote shell reads the agent and the card of the keys where the flavor has them";
    outcome = attrNames shell.dependencies.keys;
    expectation = [
      "agent"
      "card"
    ];
  }
]
