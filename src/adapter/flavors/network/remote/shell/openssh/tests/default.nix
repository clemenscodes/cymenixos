{ core, platform }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    isString
    match
    readFile
    split
    ;
  inherit (core.module_system) filling type;
  node_path = "flavors/network/remote/shell";
  openssh = platform.tree.nodes.${node_path}.adapters.openssh;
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
  key_outcome =
    authorized_keys:
    openssh.implementation {
      node = {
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
  implementation = key_outcome { alice = [ "ssh-ed25519 AAAA alice" ]; };
  configuration_lines = split "\n" (readFile ../foreign_code/sshd_config);
  root_login_line =
    line: isString line && match "PermitRootLogin .*" line != null;
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  contribution_of =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = contribution_of "flavors.base.hierarchy";
  firewall_work = contribution_of "flavors.network.protection.firewall";
  service = head (contribution_of "flavors.startup.init").services;
  step = head hierarchy.steps.transition;
  argument_text = argument: argument.text;
  error_path = stated_error: stated_error.path;
  file_path = file: file.path;
in
[
  {
    name = "an openssh refuses every password by default";
    outcome = (filled_settings { }).login;
    expectation.password = "refusal";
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
    name = "an openssh with a known host and a password acceptance conforms";
    outcome = settings_errors {
      login.password = "acceptance";
      known_hosts.forge = {
        host_names = [ "forge.example.org" ];
        public_key = "ssh-ed25519 BBBB";
      };
    };
    expectation = [ ];
  }
  {
    name = "a password policy that the adapter does not name is refused";
    outcome = settings_errors { login.password = "tolerance"; };
    expectation = [ "type_mismatch" ];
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
        (contribution_of "flavors.security.authentication.stack").services;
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
