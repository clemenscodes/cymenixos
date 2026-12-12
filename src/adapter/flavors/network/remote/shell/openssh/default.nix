{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    dirOf
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    gawk
    lib
    openssh
    writeShellApplication
    writeText
    ;
  inherit (lib) mapAttrsToList optional;
  inherit (structure) field;
  known_host = structure "known host" {
    host_names = field (type.list type.text) { };
    public_key = field type.text { };
  };
  admission = type.enumeration [
    "admission"
    "refusal"
  ];
  login = structure "openssh login" {
    root = field (type.enumeration [
      "refusal"
      "key"
      "acceptance"
    ]) { default = "refusal"; };
    keyboard_interaction = field (type.enumeration [
      "refusal"
      "acceptance"
    ]) { default = "refusal"; };
  };
  authorized_keys_settings = structure "openssh authorized keys" {
    home_files = field (type.enumeration [
      "acceptance"
      "refusal"
    ]) { default = "acceptance"; };
  };
  socket = structure "openssh forwarded socket" {
    leftover = field (type.enumeration [
      "preservation"
      "removal"
    ]) { default = "preservation"; };
  };
  forwarding_settings = structure "openssh forwarding" {
    local = field admission { default = "admission"; };
    remote = field admission { default = "admission"; };
    gateway = field admission { default = "refusal"; };
    agent = field admission { default = "admission"; };
    display = field admission { default = "refusal"; };
    socket = field socket { default = { }; };
  };
  answer_values = {
    refusal = "no";
    acceptance = "yes";
    admission = "yes";
    preservation = "no";
    removal = "yes";
  };
  root_login_values = {
    refusal = "no";
    key = "prohibit-password";
    acceptance = "yes";
  };
  port_forwarding_values = {
    admission.admission = "yes";
    admission.refusal = "local";
    refusal.admission = "remote";
    refusal.refusal = "no";
  };
  home_key_files = {
    acceptance = [ "%h/.ssh/authorized_keys" ];
    refusal = [ ];
  };
  port_line = port: "Port ${toString port}";
  known_host_line =
    _: host: "${concatStringsSep "," host.host_names} ${host.public_key}";
  authorized_keys_file =
    account: keys:
    let
      keys_file = writeText "authorized_keys-${account}" (
        concatStringsSep "\n" keys + "\n"
      );
    in
    {
      path = "/etc/ssh/authorized_keys.d/${account}";
      source = "${keys_file}";
    };
  tcp_opening = port: {
    protocol = "transmission_control_protocol";
    inherit port;
  };
  configuration_template = readFile ./foreign_code/sshd_config;
  root_key_error = cymenixos.error.mismatch.type {
    path = [
      "authorized_keys"
      "root"
    ];
    expectation = "keys of accounts, which reach the authority of the machine through its grants";
    finding = "keys of root, which sshd refuses";
  };
  daemon_arguments = [
    "-D"
    "-e"
    "-f"
    "/etc/ssh/sshd_config"
  ];
  daemon_invocation = process.invocation "${openssh}/bin/sshd" daemon_arguments;
in
adapter {
  port = ports.flavors.network.remote.shell;
  name = "openssh";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.security.authentication.stack
    ports.flavors.network.protection.firewall
    ports.flavors.base.hierarchy
  ];
  settings = structure "openssh" {
    known_hosts = field (type.map known_host) { default = { }; };
    minimum_modulus_bits = field type.integer { default = 3071; };
    login = field login { default = { }; };
    authorized_keys = field authorized_keys_settings { default = { }; };
    forwarding = field forwarding_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) authorized_keys host_key;
      inherit (settings) forwarding login;
      host_key_file = host_key.file;
      root_refusal = login.root == "refusal";
      port_lines = concatStringsSep "\n" (map port_line node.ports);
      key_files = home_key_files.${settings.authorized_keys.home_files} ++ [
        "/etc/ssh/authorized_keys.d/%u"
      ];
      port_forwarding =
        port_forwarding_values.${forwarding.local}.${forwarding.remote};
      configuration_text =
        replaceStrings
          [
            "@password_authentication@"
            "@keyboard_interaction@"
            "@root_login@"
            "@agent_forwarding@"
            "@port_forwarding@"
            "@gateway_ports@"
            "@display_forwarding@"
            "@socket_unlink@"
            "@authorized_keys_files@"
            "@port_lines@"
            "@sftp_server@"
            "@host_key_file@"
          ]
          [
            answer_values.${node.login.password}
            answer_values.${login.keyboard_interaction}
            root_login_values.${login.root}
            answer_values.${forwarding.agent}
            port_forwarding
            answer_values.${forwarding.gateway}
            answer_values.${forwarding.display}
            answer_values.${forwarding.socket.leftover}
            (concatStringsSep " " key_files)
            port_lines
            "${openssh}/libexec/sftp-server"
            host_key_file
          ]
          configuration_template;
      configuration = writeText "sshd_config" configuration_text;
      known_host_lines = mapAttrsToList known_host_line settings.known_hosts;
      known_hosts_text = concatStringsSep "\n" known_host_lines + "\n";
      known_hosts_file = writeText "ssh_known_hosts" known_hosts_text;
      account_key_files = mapAttrsToList authorized_keys_file authorized_keys;
      host_key_directory = dirOf host_key_file;
      comment_option =
        if host_key.comment == null then "" else "-C '${host_key.comment}'";
      minimum_bits = toString settings.minimum_modulus_bits;
      package_moduli = "${openssh}/etc/ssh/moduli";
      key_script = writeShellApplication {
        name = "prepare-ssh";
        runtimeInputs = [
          openssh
          gawk
          coreutils
        ];
        text = ''
          if [ ! -s "${host_key_file}" ]; then
            if [ ! -h "${host_key_file}" ]; then
              rm --force "${host_key_file}"
            fi
            mkdir --parents "${host_key_directory}"
            chmod 0755 "${host_key_directory}"
            ssh-keygen -q -t ed25519 ${comment_option} -f "${host_key_file}" -N ""
            sync --file-system "${host_key_file}"
          fi
          awk '$5 >= ${minimum_bits}' "${package_moduli}" > /etc/ssh/moduli.new
          mv /etc/ssh/moduli.new /etc/ssh/moduli
        '';
      };
      preparation_program = "${key_script}/bin/prepare-ssh";
      preparation_invocation = process.invocation preparation_program [ ];
      preparation_step = process.step "ssh_preparation" preparation_invocation {
        predecessors = [ "activation" ];
      };
    in
    {
      errors = optional (root_refusal && authorized_keys ? root) root_key_error;
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "sshd";
              log.name = "sshd";
              invocation = daemon_invocation;
            }
          ];
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [ { name = "sshd"; } ];
        })
        (contribution ports.flavors.network.protection.firewall {
          openings = map tcp_opening node.ports;
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ openssh ];
          service_accounts = [ { name = "sshd"; } ];
          directories = [
            {
              path = "/etc/ssh";
              mode = "0755";
            }
          ];
          configuration_files = [
            {
              path = "/etc/ssh/sshd_config";
              source = "${configuration}";
            }
            {
              path = "/etc/ssh/ssh_known_hosts";
              source = "${known_hosts_file}";
            }
          ]
          ++ account_key_files;
          steps.transition = [ preparation_step ];
        })
      ];
    };
}
