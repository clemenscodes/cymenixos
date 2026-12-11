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
      alice ? { },
      user ? "alice",
    }:
    fixture.instance {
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
    name = "openssh starts its agent with the first login of its user";
    outcome = map service_name (session_values [
      "services"
      "login"
    ]);
    expectation = [ "ssh_agent" ];
  }
  {
    name = "every session of the user finds the socket of the agent through pam_env";
    outcome = session_variables contributions;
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
]
