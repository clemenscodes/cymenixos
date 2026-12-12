{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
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
    dependencies = { };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  login_outcome =
    password: authorized_keys:
    openssh.implementation (outcome_arguments password authorized_keys { });
  key_outcome = login_outcome "refusal";
  implementation = key_outcome { alice = [ "ssh-ed25519 AAAA alice" ]; };
  configuration_lines =
    password: adapter_settings:
    let
      outcome = openssh_text.implementation (
        outcome_arguments password { } adapter_settings
      );
      receiver_presence =
        contribution: receiver_name contribution == "flavors.base.hierarchy";
      outcome_hierarchy =
        (head (filter receiver_presence outcome.contributions)).value;
      configuration_file = head outcome_hierarchy.configuration_files;
    in
    filter isString (split "\n" configuration_file.source);
  setting_lines =
    adapter_settings: keywords:
    let
      keyword_presence = line: elem (head (split " " line)) keywords;
    in
    filter keyword_presence (configuration_lines "refusal" adapter_settings);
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
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = receiver_contribution "flavors.base.hierarchy";
  firewall_work = receiver_contribution "flavors.network.protection.firewall";
  service = head (receiver_contribution "flavors.startup.init").services;
  step = head hierarchy.steps.transition;
  argument_text = argument: argument.text;
  error_path = stated_error: stated_error.path;
  file_path = file: file.path;
in
[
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
          "acceptance"
          "refusal"
        ];
    expectation = [
      [ "PasswordAuthentication yes" ]
      [ ]
    ];
  }
  {
    name = "the password of the login is no setting of openssh but of its port";
    outcome = settings_errors { login.password = "acceptance"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "an openssh keeps no known host and a modulus of 3071 bits";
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
    name = "an openssh contributes to four receivers";
    outcome = map receiver_name implementation.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.security.authentication.stack"
      "flavors.network.protection.firewall"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "an openssh runs the daemon in the foreground with its file";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "sshd";
      program = "sshd";
      arguments = [
        "-D"
        "-e"
        "-f"
        "/etc/ssh/sshd_config"
      ];
    };
  }
  {
    name = "an openssh hands the authentication and the firewall their work";
    outcome = {
      authentication =
        (receiver_contribution "flavors.security.authentication.stack").services;
      inherit (firewall_work) openings;
    };
    expectation = {
      authentication = [ { name = "sshd"; } ];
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
    outcome = map file_path hierarchy.configuration_files;
    expectation = [
      "/etc/ssh/sshd_config"
      "/etc/ssh/ssh_known_hosts"
      "/etc/ssh/authorized_keys.d/alice"
    ];
  }
  {
    name = "an openssh keeps its account and prepares its keys";
    outcome = {
      accounts = hierarchy.service_accounts;
      inherit (step) name predecessors;
      program = baseNameOf step.invocation.program;
    };
    expectation = {
      accounts = [ { name = "sshd"; } ];
      name = "ssh_preparation";
      predecessors = [ "activation" ];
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
          outcome_arguments "refusal" { root = [ "ssh-ed25519 AAAA" ]; } {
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
      login.keyboard_interaction = "acceptance";
      authorized_keys.home_files = "refusal";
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
        local = "refusal";
        gateway = "admission";
        agent = "refusal";
        display = "admission";
        socket.leftover = "removal";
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
