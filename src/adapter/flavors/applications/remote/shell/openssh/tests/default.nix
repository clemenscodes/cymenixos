{ cymenixos, platform }:
let
  inherit (cymenixos) contribution;
  inherit (builtins) filter;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    entry_paths
    file_source
    program_names
    session_variables
    ;
  server.address = "192.0.2.1";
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
  inherit (default_instance) contributions;
  session_values =
    path: contribution.values ([ "session" ] ++ path) contributions;
  service_name = service: service.name;
  argument_text = argument: argument.text;
  service_arguments = service: map argument_text service.invocation.arguments;
  agent_instance = shell_instance { shell.agent = { }; };
  agent_values =
    path: contribution.values ([ "session" ] ++ path) agent_instance.contributions;
  defaults_configuration =
    defaults:
    file_source ".ssh/config"
      (shell_instance {
        shell = {
          hosts = { inherit server; };
          inherit defaults;
        };
      }).contributions;
  private_presence = directory: directory.mode == "0700";
  private_paths =
    let
      directories = contribution.values [ "directories" ] contributions;
      private_directories = filter private_presence directories;
      directory_path = directory: directory.path;
    in
    map directory_path private_directories;
  configuration_file = text: "${writeText "ssh-config" text}";
  configuration =
    hosts:
    file_source ".ssh/config"
      (shell_instance { shell = { inherit hosts; }; }).contributions;
  key_applications = {
    agent.adapter = "gnupg";
    card.adapter = "p11_kit";
  };
  key_configuration =
    keys: forwardings:
    file_source ".ssh/config"
      (shell_instance {
        inherit keys;
        shell.hosts.server = server // {
          forwardings.keys = forwardings;
        };
      }).contributions;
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
    identity.offering = "exclusivity";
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
    file_source ".ssh/config" role_instance.contributions;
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
    outcome = program_names contributions;
    expectation = [ "openssh" ];
  }
  {
    name = "openssh installs the declared package of its client";
    outcome =
      program_names
        (shell_instance {
          shell.adapters.openssh.package = cymenixos.packages.hello;
        }).contributions;
    expectation = [ "hello" ];
  }
  {
    name = "openssh places the configuration of its client in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ ".ssh/config" ];
  }
  {
    name = "openssh keeps the directories of its keys private to its user";
    outcome = private_paths;
    expectation = [
      ".ssh"
      ".config/ssh"
    ];
  }
  {
    name = "the machine keeps the directory of the keys of openssh across starts";
    outcome = contribution.values [ "persistence" "directories" ] contributions;
    expectation = [ ".ssh" ];
  }
  {
    name = "openssh starts no agent by default";
    outcome = {
      services = session_values [
        "services"
        "login"
      ];
      variables = session_variables contributions;
    };
    expectation = {
      services = [ ];
      variables = [ ];
    };
  }
  {
    name = "openssh starts its declared agent with the first login of its user";
    outcome = map service_name (agent_values [
      "services"
      "login"
    ]);
    expectation = [ "ssh_agent" ];
  }
  {
    name = "an agent without a key lifetime keeps its keys";
    outcome = map service_arguments (agent_values [
      "services"
      "login"
    ]);
    expectation = [ [ ] ];
  }
  {
    name = "the key lifetime of the agent reaches ssh-agent in seconds";
    outcome = map service_arguments (
      contribution.values [ "session" "services" "login" ]
        (shell_instance { shell.agent.key_lifetime.milliseconds = 3600000; })
        .contributions
    );
    expectation = [
      [
        "-t"
        "3600"
      ]
    ];
  }
  {
    name = "every session of the user finds the socket of the agent through pam_env";
    outcome = session_variables agent_instance.contributions;
    expectation = [
      {
        name = "SSH_AUTH_SOCK";
        value = "\${XDG_RUNTIME_DIR}/ssh-agent";
        separator = null;
      }
    ];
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
        forwardings.remote = [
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
    name = "the port, the jump, the keep alive and the agent forwarding of a host reach its block";
    outcome = configuration {
      server = server // {
        port = 2222;
        jump = "gateway";
        keep_alive.interval.milliseconds = 30000;
        forwardings.agent = "presence";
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
      keep_alive.interval.milliseconds = 60000;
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
      agent = "presence";
      card = "presence";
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
      agent = "presence";
      card = "absence";
    };
    expectation = configuration_file ''
      Host server
        HostName 192.0.2.1
        RemoteForward /run/user/%i/gnupg-remote/%L/S.gpg-agent /run/user/%i/gnupg/S.gpg-agent
    '';
  }
  {
    name = "a forwarding of the keys without an agent and a card of the flavor is an error";
    outcome =
      map key_error_path
        (shell_instance {
          shell.hosts.server = server // {
            forwardings.keys = {
              agent = "presence";
              card = "presence";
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
          forwardings.keys.agent = "absence";
        };
      }).errors;
    expectation = [ ];
  }
]
