{
  cymenixos,
  fixture,
}:
let
  inherit (builtins) filter;
  inherit (cymenixos.packages) writeText;
  inherit (fixture)
    entry_paths
    file_source
    program_names
    session_variables
    ;
  server.address = "192.0.2.1";
  identity_key = fixture.secret;
  shell_instance =
    {
      shell ? { },
      keys ? { },
      alice ? { },
      user ? "alice",
    }:
    fixture.instance {
      applications.keys = keys;
      applications.remote.shell = {
        adapter = [ "openssh" ];
      }
      // shell;
      key = "remote.shell.adapters.openssh";
      inherit alice user;
    };
  default_instance = shell_instance { };
  homes = default_instance.realization.home;
  session_values =
    path: cymenixos.linux.field_values ([ "session" ] ++ path) homes;
  defaults_configuration =
    defaults:
    file_source ".ssh/config"
      (shell_instance {
        shell = {
          hosts = { inherit server; };
          inherit defaults;
        };
      }).realization.home;
  private_presence = directory: directory.mode == "0700";
  private_paths =
    let
      directories = cymenixos.linux.field_values [ "directories" ] homes;
      private_directories = filter private_presence directories;
      directory_path = directory: directory.path;
    in
    map directory_path private_directories;
  configuration_file = text: "${writeText "ssh-config" text}";
  configuration =
    hosts:
    file_source ".ssh/config"
      (shell_instance { shell = { inherit hosts; }; }).realization.home;
  key_applications = {
    agent.adapter = [ "gnupg" ];
    card.adapter = [ "p11_kit" ];
  };
  key_configuration =
    keys: forwardings:
    file_source ".ssh/config"
      (shell_instance {
        inherit keys;
        shell.hosts.server = server // {
          forwardings.keys = forwardings;
        };
      }).realization.home;
  key_error_path = stated_error: {
    inherit (stated_error) variant path;
  };
  forwarding_error = user: key_name: {
    variant = "concern_absence";
    path = [
      "preferences"
      user
      "flavors"
      "console"
      "applications"
      "remote"
      "shell"
      "adapters"
      "openssh"
      "hosts"
      "server"
      "forwardings"
      "keys"
      key_name
    ];
  };
  exclusive_server = server // {
    identity.exclusivity = true;
  };
  fallback_server = server // {
    fallback = {
      condition = "true";
      address = "10.0.0.1";
    };
  };
  user_configuration =
    user:
    let
      role_instance = shell_instance {
        shell.hosts = { inherit server; };
        alice.applications.remote.shell.hosts.laptop.address = "192.0.2.2";
        inherit user;
      };
    in
    file_source ".ssh/config" role_instance.realization.home;
  server_text = ''
    Host server
      HostName 192.0.2.1
  '';
  laptop_text = ''
    Host laptop
      HostName 192.0.2.2

    Host server
      HostName 192.0.2.1
  '';
  alias_instance = shell_instance {
    shell.hosts = {
      amaru.address = "192.0.2.1";
      nani.address = "192.0.2.2";
    };
  };
in
[
  {
    name = "openssh offers the alias of every host to the ports that reach the machines";
    outcome = alias_instance.interface.aliases;
    expectation = [
      "amaru"
      "nani"
    ];
  }
  {
    name = "a machine whose remote shell is openssh assembles";
    outcome = map cymenixos.error.description default_instance.errors;
    expectation = [ ];
  }
  {
    name = "openssh installs its client";
    outcome = program_names homes;
    expectation = [ "openssh" ];
  }
  {
    name = "openssh installs the declared package of its client";
    outcome =
      program_names
        (shell_instance {
          shell.adapters.openssh.package = cymenixos.packages.hello;
        }).realization.home;
    expectation = [ "hello" ];
  }
  {
    name = "openssh writes the configuration of its client in the home";
    outcome = entry_paths "files" homes;
    expectation = [ ".ssh/config" ];
  }
  {
    name = "openssh retains the directories of its keys private to its user";
    outcome = private_paths;
    expectation = [
      ".ssh"
      ".config/ssh"
    ];
  }
  {
    name = "the machine retains the directory of the keys of openssh across starts";
    outcome = cymenixos.linux.field_values [ "persistence" "directories" ] homes;
    expectation = [ ".ssh" ];
  }
  {
    name = "openssh starts no agent and names no socket of an agent";
    outcome = {
      services = session_values [
        "services"
        "login"
      ];
      variables = session_variables homes;
    };
    expectation = {
      services = [ ];
      variables = [ ];
    };
  }
  {
    name = "a host is a block Host with its address as HostName";
    outcome = configuration { inherit server; };
    expectation = configuration_file server_text;
  }
  {
    name = "an exclusive identity adds IdentitiesOnly yes to its host";
    outcome = configuration { server = exclusive_server; };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1
        IdentitiesOnly yes
    '';
  }
  {
    name = "the key of an identity is a secret named by the host or the defaults that state it";
    outcome =
      let
        homes =
          (shell_instance {
            shell = {
              hosts.server = server // {
                identity.key = identity_key;
              };
              defaults.identity.key = identity_key;
            };
          }).realization.home;
      in
      {
        secrets = map (secret: secret.name) (
          cymenixos.linux.field_values [ "secrets" ] homes
        );
        configuration = file_source ".ssh/config" homes;
      };
    expectation = {
      secrets = [
        "openssh/hosts/server/identity"
        "openssh/identity"
      ];
      configuration = configuration_file ''
        Host server
          HostName 192.0.2.1
          IdentityFile ${fixture.published_secret "alice" "openssh/hosts/server/identity"}

        Host *
          IdentityFile ${fixture.published_secret "alice" "openssh/identity"}
      '';
    };
  }
  {
    name = "a fallback is a block Match before the block of its host";
    outcome = configuration { server = fallback_server; };
    expectation = configuration_file ''
      Match originalhost server exec "true"
        HostName 10.0.0.1

      Host server
        HostName 192.0.2.1
    '';
  }
  {
    name = "a host alice adds reaches the configuration of alice and never that of bob";
    outcome = {
      alice = user_configuration "alice";
      bob = user_configuration "bob";
    };
    expectation = {
      alice = configuration_file laptop_text;
      bob = configuration_file server_text;
    };
  }
  {
    name = "a remote forwarding is a line RemoteForward of its host";
    outcome = configuration {
      server = server // {
        forwardings.remote_sockets = [
          {
            host_socket = "/run/remote/S.gpg-agent";
            local_socket = "/run/local/S.gpg-agent.extra";
          }
        ];
      };
    };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1
        RemoteForward /run/remote/S.gpg-agent /run/local/S.gpg-agent.extra
    '';
  }
  {
    name = "the port, the jump, the keepalive and the agent forwarding of a host reach its block";
    outcome = configuration {
      server = server // {
        port = 2222;
        jump = "gateway";
        keepalive_interval.milliseconds = 30000;
        forwardings.agent = true;
      };
    };
    expectation = configuration_file ''
      Host server
        ForwardAgent yes
        HostName 192.0.2.1
        Port 2222
        ProxyJump gateway
        ServerAliveInterval 30
    '';
  }
  {
    name = "the defaults are a block Host * after every host";
    outcome = defaults_configuration {
      account = "alice";
      keepalive_interval.milliseconds = 60000;
    };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1

      Host *
        ServerAliveInterval 60
        User alice
    '';
  }
  {
    name = "defaults that state nothing add no block";
    outcome = defaults_configuration { };
    expectation = configuration_file server_text;
  }
  {
    name = "a host that reaches the agent and the card forwards the sockets their ports name";
    outcome = key_configuration key_applications {
      agent = true;
      card = true;
    };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1
        RemoteForward /run/user/%i/gnupg-remote/%L/S.gpg-agent /run/user/%i/gnupg/S.gpg-agent
        RemoteForward /run/user/%i/p11-kit-remote/%L/pkcs11 /run/user/%i/p11-kit/pkcs11
    '';
  }
  {
    name = "a host that declines the card forwards the agent alone";
    outcome = key_configuration key_applications {
      agent = true;
      card = false;
    };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1
        RemoteForward /run/user/%i/gnupg-remote/%L/S.gpg-agent /run/user/%i/gnupg/S.gpg-agent
    '';
  }
  {
    name = "an agent of the keys without sockets reaches no forwarding of a host";
    outcome = key_configuration {
      agent.adapter = [
        "gnupg"
        "openssh"
      ];
    } { agent = true; };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1
        RemoteForward /run/user/%i/gnupg-remote/%L/S.gpg-agent /run/user/%i/gnupg/S.gpg-agent
    '';
  }
  {
    name = "a forwarding of the agent whose agents state no sockets is an error";
    outcome =
      map key_error_path
        (shell_instance {
          keys.agent.adapter = [ "openssh" ];
          shell.hosts.server = server // {
            forwardings.keys.agent = true;
          };
        }).errors;
    expectation = [
      (forwarding_error "alice" "agent")
      (forwarding_error "bob" "agent")
    ];
  }
  {
    name = "a forwarding of the keys without an agent and a card of the flavor is an error";
    outcome =
      map key_error_path
        (shell_instance {
          shell.hosts.server = server // {
            forwardings.keys = {
              agent = true;
              card = true;
            };
          };
        }).errors;
    expectation = [
      (forwarding_error "alice" "agent")
      (forwarding_error "alice" "card")
      (forwarding_error "bob" "agent")
      (forwarding_error "bob" "card")
    ];
  }
  {
    name = "a declined forwarding of the keys without an agent of the flavor is no error";
    outcome =
      (shell_instance {
        shell.hosts.server = server // {
          forwardings.keys.agent = false;
        };
      }).errors;
    expectation = [ ];
  }
]
