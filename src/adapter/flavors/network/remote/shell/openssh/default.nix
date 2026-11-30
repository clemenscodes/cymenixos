{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    concatStringsSep
    dirOf
    readFile
    replaceStrings
    ;
  inherit (packages)
    coreutils
    gawk
    lib
    openssh
    writeShellApplication
    writeText
    ;
  inherit (lib) mapAttrsToList optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  known_host = structure "known host" {
    host_names = field (type.list type.text) { };
    public_key = field type.text { };
  };
  login_structure = structure "openssh login" {
    password = field (type.enumeration [
      "refusal"
      "acceptance"
    ]) { default = "refusal"; };
  };
  password_authentication_values = {
    refusal = "no";
    acceptance = "yes";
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
  root_key_error = core.module_system.error.mismatch.type {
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
    login = field login_structure { default = { }; };
    known_hosts = field (type.map known_host) { default = { }; };
    minimum_modulus_bits = field type.integer { default = 3071; };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (node) authorized_keys host_key;
      host_key_file = host_key.file;
      port_lines = concatStringsSep "\n" (map port_line node.ports);
      configuration_text =
        replaceStrings
          [
            "@password_authentication@"
            "@port_lines@"
            "@sftp_server@"
            "@host_key_file@"
          ]
          [
            password_authentication_values.${settings.login.password}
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
            ssh-keygen -t ed25519 ${comment_option} -f "${host_key_file}" -N ""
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
      errors = optional (authorized_keys ? root) root_key_error;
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
