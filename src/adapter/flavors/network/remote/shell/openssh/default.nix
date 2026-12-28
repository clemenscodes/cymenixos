{ cymenixos, ... }:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    dirOf
    readFile
    replaceStrings
    ;
  inherit (cymenixos)
    adapter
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
  login = structure "openssh login" {
    root = field (type.option (
      type.enumeration [
        "key"
        "password"
      ]
    )) { default = null; };
    keyboard_interaction = field type.boolean { default = false; };
  };
  authorized_keys_settings = structure "openssh authorized keys" {
    home_files = field type.boolean { default = true; };
  };
  socket = structure "openssh forwarded socket" {
    removal = field type.boolean { default = false; };
  };
  forwarding_settings = structure "openssh forwarding" {
    local_ports = field type.boolean { default = true; };
    remote_ports = field type.boolean { default = true; };
    gateway = field type.boolean { default = false; };
    agent = field type.boolean { default = true; };
    display = field type.boolean { default = false; };
    socket = field socket { default = { }; };
  };
  answer = admission: if admission then "yes" else "no";
  root_login_values = {
    key = "prohibit-password";
    password = "yes";
  };
  root_login_value =
    root: if root == null then "no" else root_login_values.${root};
  port_forwarding_value =
    local: remote:
    if local && remote then
      "yes"
    else if local then
      "local"
    else if remote then
      "remote"
    else
      "no";
  home_key_files =
    home_files: if home_files then [ "%h/.ssh/authorized_keys" ] else [ ];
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
in
adapter {
  port = ports.flavors.network.remote.shell;
  name = "openssh";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "services"
    "authentication"
    "firewall"
    "root"
    "secrets"
  ];
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  required_realizations = [
    "authentication"
    "root"
  ];
  settings = structure "openssh" {
    private_host_key = field (type.option cymenixos.secrets.structures.secret) {
      default = null;
    };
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
      dependencies,
      ...
    }:
    let
      inherit (node) authorized_keys host_key;
      inherit (settings) forwarding login;
      host_key_file =
        if host_key.file == null then
          "/etc/ssh/ssh_host_ed25519_key"
        else
          host_key.file;
      host_key_readings = optional (settings.private_host_key != null) (
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "adapters"
            "openssh"
            "private_host_key"
          ];
          name = "remote_shell/host_key";
          source = settings.private_host_key;
        }
      );
      host_key_offer = reading: reading.offer // { provision_path = host_key_file; };
      host_key_secrets = map host_key_offer host_key_readings;
      secret_errors = concatMap (reading: reading.errors) host_key_readings;
      root_refusal = login.root == null;
      port_lines = concatStringsSep "\n" (map port_line node.ports);
      key_files = home_key_files settings.authorized_keys.home_files ++ [
        "/etc/ssh/authorized_keys.d/%u"
      ];
      port_forwarding = port_forwarding_value forwarding.local_ports forwarding.remote_ports;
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
            (answer node.login.password)
            (answer login.keyboard_interaction)
            (root_login_value login.root)
            (answer forwarding.agent)
            port_forwarding
            (answer forwarding.gateway)
            (answer forwarding.display)
            (answer forwarding.socket.removal)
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
            ${key_absence_text}
          fi
          awk '$5 >= ${minimum_bits}' "${package_moduli}" > /etc/ssh/moduli.new
          mv /etc/ssh/moduli.new /etc/ssh/moduli
        '';
      };
      key_generation_text = ''
        if [ ! -h "${host_key_file}" ]; then
          rm --force "${host_key_file}"
        fi
        mkdir --parents "${host_key_directory}"
        chmod 0755 "${host_key_directory}"
        ssh-keygen -q -t ed25519 ${comment_option} -f "${host_key_file}" -N ""
        sync --file-system "${host_key_file}"
      '';
      key_refusal_text = ''
        echo "error: prepare-ssh: no provisioned host key at ${host_key_file}" >&2
        exit 1
      '';
      key_absence_text =
        if settings.private_host_key == null then
          key_generation_text
        else
          key_refusal_text;
      daemon_script = writeShellApplication {
        name = "sshd-start";
        runtimeInputs = [ coreutils ];
        text = ''
          if [ ! -s "${host_key_file}" ]; then
            echo "error: sshd-start: no host key at ${host_key_file}" >&2
            exec sleep infinity
          fi
          exec ${openssh}/bin/sshd ${concatStringsSep " " daemon_arguments}
        '';
      };
      started_daemon = process.invocation "${daemon_script}/bin/sshd-start" [ ];
      preparation_program = "${key_script}/bin/prepare-ssh";
      preparation_invocation = process.invocation preparation_program [ ];
      host_key_probe = cymenixos.linux.probe {
        name = "host_key";
        expectation = "host key unchanged";
        runtime_inputs = [ openssh ];
        text = ''
          host_key=${host_key_file}
          public_key=$(ssh-keygen -y -f "$host_key")
          key_text=$(echo "$public_key" | cut --delimiter " " --fields 2)
          record="$host_key.probe"
          if [ ! -e "$record" ]; then
            echo "$key_text" > "$record"
            sync --file-system "$record"
          fi
          if [ "$(cat "$record")" != "$key_text" ]; then
            echo "probe: host key changed since first start"
            exit 1
          fi
        '';
      };
    in
    {
      errors =
        optional (root_refusal && authorized_keys ? root) root_key_error
        ++ secret_errors;
      interface.authorized_keys = node.authorized_keys;
      interface.realization = {
        probes = [ { probes = [ host_key_probe ]; } ];
        secrets = [ { secrets = host_key_secrets; } ];
        services = [
          {
            services = [
              {
                name = "sshd";
                log.name = "sshd";
                invocation = started_daemon;
              }
            ];
          }
        ];
        authentication = [
          {
            services = [
              {
                name = "sshd";
                purpose = "remote_login";
              }
            ];
          }
        ];
        firewall = [
          {
            openings = map tcp_opening node.ports;
          }
        ];
        root = [
          {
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
            phases.transition = [ preparation_invocation ];
          }
        ];
      };
    };
}
