{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    dirOf
    filter
    toString
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    coreutils
    dropbear
    writeShellApplication
    writeText
    ;
  account_error =
    account:
    error.mismatch.type {
      path = [
        "authorized_keys"
        account
      ];
      expectation = "keys of root alone, the one account of a system that dropbear admits";
      finding = "keys of the account ${account}";
    };
  openssh_marker = "-----BEGIN OPENSSH PRIVATE KEY-----";
  tcp_opening = port: {
    protocol = "transmission_control_protocol";
    inherit port;
  };
  forwarding_arguments =
    remote_forwarding:
    if remote_forwarding then
      [ "-j" ]
    else
      [
        "-j"
        "-k"
      ];
  password_arguments = password: if password then [ ] else [ "-s" ];
  daemon_invocation =
    password: remote_forwarding: host_key_file: port:
    process.invocation "${dropbear}/bin/dropbear" (
      [
        "-F"
        "-E"
      ]
      ++ password_arguments password
      ++ forwarding_arguments remote_forwarding
      ++ [
        "-r"
        host_key_file
        "-p"
        (toString port)
      ]
    );
  daemon_service = password: remote_forwarding: host_key_file: port: {
    name = "dropbear-${toString port}";
    log.name = "dropbear-${toString port}";
    invocation =
      daemon_invocation password remote_forwarding host_key_file port
      // {
        environment.PATH = "/usr/local/bin:/usr/bin";
      };
  };
in
adapter {
  port = ports.flavors.network.remote.shell;
  name = "dropbear";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "firewall"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "dropbear" {
    remote_forwarding = structure.field type.boolean { default = false; };
  };
  implementation =
    { node, settings, ... }:
    let
      host_key_file =
        if node.host_key.file == null then
          "/etc/dropbear/dropbear_ed25519_host_key"
        else
          node.host_key.file;
      root_keys = node.authorized_keys.root or [ ];
      keys_file = writeText "authorized_keys-root" (
        concatStringsSep "\n" root_keys + "\n"
      );
      unserved_accounts = filter (account: account != "root") (
        attrNames node.authorized_keys
      );
      key_script = writeShellApplication {
        name = "prepare-dropbear";
        runtimeInputs = [
          coreutils
          dropbear
        ];
        text = ''
          if [ ! -s "${host_key_file}" ]; then
            rm --force "${host_key_file}"
            mkdir --parents "${dirOf host_key_file}"
            dropbearkey -t ed25519 -f "${host_key_file}"
            sync --file-system "${host_key_file}"
          elif [ "$(head --lines=1 "${host_key_file}")" = "${openssh_marker}" ]; then
            dropbearconvert openssh dropbear "${host_key_file}" "${host_key_file}.dropbear"
            mv "${host_key_file}.dropbear" "${host_key_file}"
          fi
        '';
      };
      preparation_invocation =
        process.invocation "${key_script}/bin/prepare-dropbear"
          [ ];
    in
    {
      errors = map account_error unserved_accounts;
      interface.authorized_keys = node.authorized_keys;
      interface.realization = {
        services = [
          {
            services = map (daemon_service node.login.password settings.remote_forwarding
              host_key_file
            ) node.ports;
          }
        ];
        firewall = [
          {
            openings = map tcp_opening node.ports;
          }
        ];
        root = [
          {
            programs = [ dropbear ];
            directories = [
              {
                path = "/root/.ssh";
                mode = "0700";
              }
            ];
            configuration_files = [
              {
                path = "/root/.ssh/authorized_keys";
                source = "${keys_file}";
              }
            ];
            phases.transition = [ preparation_invocation ];
          }
        ];
      };
    };
}
