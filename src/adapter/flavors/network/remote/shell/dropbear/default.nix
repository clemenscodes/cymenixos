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
    contribution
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
  tcp_opening = port: {
    protocol = "transmission_control_protocol";
    inherit port;
  };
  forwarding_arguments = {
    refusal = [
      "-j"
      "-k"
    ];
    admission = [ "-j" ];
  };
  password_arguments = {
    refusal = [ "-s" ];
    acceptance = [ ];
  };
  daemon_invocation =
    password: remote_forwarding: host_key_file: port:
    process.invocation "${dropbear}/bin/dropbear" (
      [
        "-F"
        "-E"
      ]
      ++ password_arguments.${password}
      ++ forwarding_arguments.${remote_forwarding}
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
  receivers = [
    ports.flavors.startup.init
    ports.flavors.network.protection.firewall
    ports.flavors.base.hierarchy
  ];
  settings = structure "dropbear" {
    remote_forwarding = structure.field (type.enumeration [
      "refusal"
      "admission"
    ]) { default = "refusal"; };
  };
  implementation =
    { node, settings, ... }:
    let
      host_key_file = node.host_key.file;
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
          fi
        '';
      };
      preparation_invocation =
        process.invocation "${key_script}/bin/prepare-dropbear"
          [ ];
      preparation_step = process.step "dropbear_preparation" preparation_invocation {
        predecessors = [ "activation" ];
      };
    in
    {
      errors = map account_error unserved_accounts;
      contributions = [
        (contribution ports.flavors.startup.init {
          services = map (daemon_service node.login.password settings.remote_forwarding
            host_key_file
          ) node.ports;
        })
        (contribution ports.flavors.network.protection.firewall {
          openings = map tcp_opening node.ports;
        })
        (contribution ports.flavors.base.hierarchy {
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
          steps.transition = [ preparation_step ];
        })
      ];
    };
}
