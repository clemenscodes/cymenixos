{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    isString
    match
    readFile
    replaceStrings
    split
    ;
  inherit (cymenixos) filling type;
  inherit (cymenixos.packages) writeText;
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
  login_outcome =
    password: authorized_keys:
    openssh.implementation {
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
      settings = filled_settings { };
      dependencies = { };
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  key_outcome = login_outcome "refusal";
  implementation = key_outcome { alice = [ "ssh-ed25519 AAAA alice" ]; };
  configuration_template = readFile ../foreign_code/sshd_config;
  configuration_text =
    authentication:
    replaceStrings
      [
        "@password_authentication@"
        "@port_lines@"
        "@sftp_server@"
        "@host_key_file@"
      ]
      [
        authentication
        "Port 22\nPort 2222"
        "${cymenixos.packages.openssh}/libexec/sftp-server"
        "/etc/ssh/ssh_host_ed25519_key"
      ]
      configuration_template;
  password_line =
    { password, authentication }:
    let
      outcome = login_outcome password { };
      receiver_presence =
        contribution: receiver_name contribution == "flavors.base.hierarchy";
      outcome_hierarchy =
        (head (filter receiver_presence outcome.contributions)).value;
      configuration_file = head outcome_hierarchy.configuration_files;
      text = configuration_text authentication;
    in
    {
      inherit (configuration_file) source;
      line = match ".*\n(PasswordAuthentication [a-z]+)\n.*" text;
    };
  expected_line = authentication: line: {
    source = "${writeText "sshd_config" (configuration_text authentication)}";
    inherit line;
  };
  configuration_lines = split "\n" configuration_template;
  root_login_line =
    line: isString line && match "PermitRootLogin .*" line != null;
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
    outcome = map password_line [
      {
        password = "acceptance";
        authentication = "yes";
      }
      {
        password = "refusal";
        authentication = "no";
      }
    ];
    expectation = [
      (expected_line "yes" [ "PasswordAuthentication yes" ])
      (expected_line "no" [ "PasswordAuthentication no" ])
    ];
  }
  {
    name = "the login is no setting of openssh but of its port";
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
      root_login = filter root_login_line configuration_lines;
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
      settings = [ "field_excess" ];
    };
  }
]
