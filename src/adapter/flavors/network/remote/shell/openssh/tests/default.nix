{ cymenixos, fixture }:
let
  inherit (builtins)
    match
    attrNames
    baseNameOf
    elem
    filter
    head
    isString
    split
    ;
  inherit (cymenixos) filling type;
  node_path = "flavors/network/remote/shell";
  openssh = cymenixos.tree.nodes.${node_path}.adapters.openssh;
  filled_settings =
    value:
    filling {
      type = openssh.settings;
      inherit value;
    };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = openssh.settings;
        inherit value;
      }
    );
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  script_packages = cymenixos.packages // {
    writeText = _: text: text;
    writeShellApplication =
      application: "/${application.name}\n${application.text}";
  };
  openssh_script = import ../. {
    cymenixos = cymenixos // {
      packages = script_packages;
    };
  };
  script_outcome =
    adapter_settings:
    openssh_script.implementation (outcome_arguments false { } adapter_settings);
  preparation_text =
    adapter_settings:
    (head (head (script_outcome adapter_settings).interface.realization.root)
      .phases.transition).program;
  daemon_text =
    (head (head (script_outcome { }).interface.realization.services).services)
    .invocation.program;
  script_presence = pattern: text: match "[^%]*${pattern}[^%]*" text != null;
  openssh_text = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  outcome_arguments = password: authorized_keys: adapter_settings: {
    node = {
      login = { inherit password; };
      ports = [
        22
        2222
      ];
      host_key = {
        file = "/etc/ssh/ssh_host_ed25519_key";
        comment = null;
      };
      inherit authorized_keys;
    };
    settings = filled_settings adapter_settings;
    dependencies.secrets = fixture.secret_publications;
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  login_outcome =
    password: authorized_keys:
    openssh.implementation (outcome_arguments password authorized_keys { });
  key_outcome = login_outcome false;
  implementation = key_outcome { alice = [ "ssh-ed25519 AAAA alice" ]; };
  configuration_lines =
    password: adapter_settings:
    let
      outcome = openssh_text.implementation (
        outcome_arguments password { } adapter_settings
      );
      outcome_root_work = head outcome.interface.realization.root;
      configuration_file = head outcome_root_work.configuration_files;
    in
    filter isString (split "\n" configuration_file.source);
  setting_lines =
    adapter_settings: keywords:
    let
      keyword_presence = line: elem (head (split " " line)) keywords;
    in
    filter keyword_presence (configuration_lines false adapter_settings);
  forwarding_keywords = [
    "AllowAgentForwarding"
    "AllowTcpForwarding"
    "GatewayPorts"
    "X11Forwarding"
    "StreamLocalBindUnlink"
  ];
  login_keywords = [
    "KbdInteractiveAuthentication"
    "PermitRootLogin"
    "AuthorizedKeysFile"
  ];
  realization_value =
    channel: head implementation.interface.realization.${channel};
  root_work = realization_value "root";
  firewall_work = realization_value "firewall";
  service = head (realization_value "services").services;
  preparation_invocation = head root_work.phases.transition;
  argument_text = argument: argument.text;
  error_path = stated_error: stated_error.path;
  host_key_outcome =
    private_host_key:
    openssh.implementation (
      outcome_arguments false { } { inherit private_host_key; }
    );
  file_path = file: file.path;
in
[
  {
    name = "a private host key is a secret that the start writes at the file of the host key";
    outcome =
      (head (host_key_outcome fixture.secret).interface.realization.secrets).secrets;
    expectation = [
      {
        name = "remote_shell/host_key";
        source = "${fixture.secret}";
        owner = null;
        provision_path = "/etc/ssh/ssh_host_ed25519_key";
      }
    ];
  }
  {
    name = "a private host key that no adapter of the secrets claims is an error at its setting";
    outcome = map error_path (host_key_outcome fixture.unclaimed_secret).errors;
    expectation = [
      [
        "adapters"
        "openssh"
        "private_host_key"
      ]
    ];
  }
  {
    name = "an openssh accepts or refuses passwords as the login of the port states";
    outcome =
      map
        (
          password:
          filter (line: line == "PasswordAuthentication yes") (
            configuration_lines password { }
          )
        )
        [
          true
          false
        ];
    expectation = [
      [ "PasswordAuthentication yes" ]
      [ ]
    ];
  }
  {
    name = "the password of the login is no setting of openssh but of its port";
    outcome = settings_errors { login.password = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an openssh retains no known host and a modulus of 3071 bits";
    outcome = {
      inherit (filled_settings { }) known_hosts minimum_modulus_bits;
    };
    expectation = {
      known_hosts = { };
      minimum_modulus_bits = 3071;
    };
  }
  {
    name = "an openssh with a known host conforms";
    outcome = settings_errors {
      known_hosts.forge = {
        host_names = [ "forge.example.org" ];
        public_key = "ssh-ed25519 BBBB";
      };
    };
    expectation = [ ];
  }
  {
    name = "a known host without its public key misses a field";
    outcome = settings_errors {
      known_hosts.forge.host_names = [ "forge.example.org" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "an openssh offers its realization in six channels";
    outcome = attrNames implementation.interface.realization;
    expectation = [
      "authentication"
      "firewall"
      "probes"
      "root"
      "secrets"
      "services"
    ];
  }
  {
    name =
      "an openssh runs the daemon in the foreground with its file once the host key exists,"
      + " and never starts it without one";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
      daemon = script_presence "exec [^ ]*/bin/sshd -D -e -f /etc/ssh/sshd_config" daemon_text;
      refusal = script_presence "exec sleep infinity" daemon_text;
    };
    expectation = {
      name = "sshd";
      program = "sshd-start";
      arguments = [ ];
      daemon = true;
      refusal = true;
    };
  }
  {
    name =
      "an openssh generates a host key only where it declares none, and with a declared private"
      + " host key a missing key is an error, never a new key";
    outcome = {
      generated = script_presence "ssh-keygen -q -t ed25519" (preparation_text { });
      declared = script_presence "ssh-keygen -q -t ed25519" (preparation_text {
        private_host_key = fixture.secret;
      });
      refused =
        script_presence "error: prepare-ssh: no provisioned host key"
          (preparation_text {
            private_host_key = fixture.secret;
          });
    };
    expectation = {
      generated = true;
      declared = false;
      refused = true;
    };
  }
  {
    name = "an openssh hands the authentication and the firewall their work";
    outcome = {
      authentication = (realization_value "authentication").services;
      inherit (firewall_work) openings;
    };
    expectation = {
      authentication = [
        {
          name = "sshd";
          purpose = "remote_login";
        }
      ];
      openings = [
        {
          protocol = "transmission_control_protocol";
          port = 22;
        }
        {
          protocol = "transmission_control_protocol";
          port = 2222;
        }
      ];
    };
  }
  {
    name = "an openssh installs its configuration and the keys of its accounts";
    outcome = map file_path root_work.configuration_files;
    expectation = [
      "/etc/ssh/sshd_config"
      "/etc/ssh/ssh_known_hosts"
      "/etc/ssh/authorized_keys.d/alice"
    ];
  }
  {
    name = "an openssh retains its account and prepares its keys";
    outcome = {
      accounts = root_work.service_accounts;
      program = baseNameOf preparation_invocation.program;
    };
    expectation = {
      accounts = [ { name = "sshd"; } ];
      program = "prepare-ssh";
    };
  }
  {
    name = "an openssh lets no one log in as root, and a key of root is refused";
    outcome = {
      root_login = setting_lines { } [ "PermitRootLogin" ];
      errors = map error_path (key_outcome { root = [ "ssh-ed25519 AAAA" ]; }).errors;
      settings = settings_errors { login.root = "yes"; };
    };
    expectation = {
      root_login = [ "PermitRootLogin no" ];
      errors = [
        [
          "authorized_keys"
          "root"
        ]
      ];
      settings = [ "type_mismatch" ];
    };
  }
  {
    name = "an openssh that admits root by its key accepts the keys of root";
    outcome = {
      root_login = setting_lines { login.root = "key"; } [ "PermitRootLogin" ];
      inherit
        (openssh.implementation (
          outcome_arguments false { root = [ "ssh-ed25519 AAAA" ]; } {
            login.root = "key";
          }
        ))
        errors
        ;
    };
    expectation = {
      root_login = [ "PermitRootLogin prohibit-password" ];
      errors = [ ];
    };
  }
  {
    name = "an openssh that admits root by its password permits every login of root";
    outcome = setting_lines { login.root = "password"; } [ "PermitRootLogin" ];
    expectation = [ "PermitRootLogin yes" ];
  }
  {
    name = "an openssh refuses keyboard interaction and reads the keys of a home by default";
    outcome = setting_lines { } login_keywords;
    expectation = [
      "KbdInteractiveAuthentication no"
      "PermitRootLogin no"
      "AuthorizedKeysFile %h/.ssh/authorized_keys /etc/ssh/authorized_keys.d/%u"
    ];
  }
  {
    name = "a declared login and keys of the machine alone reach the configuration";
    outcome = setting_lines {
      login.keyboard_interaction = true;
      authorized_keys.home_files = false;
    } login_keywords;
    expectation = [
      "KbdInteractiveAuthentication yes"
      "PermitRootLogin no"
      "AuthorizedKeysFile /etc/ssh/authorized_keys.d/%u"
    ];
  }
  {
    name = "an openssh forwards as OpenSSH does by default";
    outcome = setting_lines { } forwarding_keywords;
    expectation = [
      "AllowAgentForwarding yes"
      "AllowTcpForwarding yes"
      "GatewayPorts no"
      "StreamLocalBindUnlink no"
      "X11Forwarding no"
    ];
  }
  {
    name = "a declared forwarding reaches the configuration";
    outcome = setting_lines {
      forwarding = {
        local_ports = false;
        gateway = true;
        agent = false;
        display = true;
        socket.removal = true;
      };
    } forwarding_keywords;
    expectation = [
      "AllowAgentForwarding no"
      "AllowTcpForwarding remote"
      "GatewayPorts yes"
      "StreamLocalBindUnlink yes"
      "X11Forwarding yes"
    ];
  }
]
