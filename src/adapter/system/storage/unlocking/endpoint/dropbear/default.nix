{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatLists
    concatMap
    concatStringsSep
    filter
    head
    replaceStrings
    toFile
    toString
    ;
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    busybox
    coreutils
    dropbear
    gnugrep
    openssh
    writeScript
    writeShellApplication
    writeText
    ;
  inherit (packages.lib) optional optionals unique;
  host_key_probe = writeShellApplication {
    name = "endpoint-host-key-probe";
    runtimeInputs = [
      coreutils
      openssh
    ];
    text = ''
      host_key="$1"
      if [ ! -f "$host_key" ]; then
        echo "probe: no host key of the endpoint at $host_key"
        exit 1
      fi
      key_record=$(stat --format "%U %a" "$host_key")
      case "$key_record" in
        "root 600" | "root 400") ;;
        *)
          echo "probe: the host key of the endpoint $host_key is $key_record"
          exit 1
          ;;
      esac
      if ! ssh-keygen -y -f "$host_key" > /dev/null 2>&1 \
        && ! ${dropbear}/bin/dropbearkey -y -f "$host_key" > /dev/null 2>&1; then
        echo "probe: $host_key contains no private key"
        exit 1
      fi
    '';
  };
  module_error = cymenixos.error.mismatch.type {
    path = [ "host_key_store" ];
    expectation = "a trusted platform module of a flavor, which seals the host key";
    finding = "no flavor with a trusted platform module";
  };
  pipe_error = cymenixos.error.mismatch.type {
    path = [ ];
    expectation = "an unlocking that states the pipe through which a typed key reaches it";
    finding = "an unlocking without a pipe";
  };
  key_error = cymenixos.error.mismatch.type {
    path = [ "account" ];
    expectation = "a remote shell of a flavor that authorizes a key of the account of the endpoint";
    finding = "no authorized key";
  };
  shell = "${busybox}/bin/busybox";
  host_key_path = "/etc/dropbear/dropbear_ed25519_host_key";
  machine_key_path = "/etc/dropbear/machine_host_key";
  sealed_key_text = unsealing: sealing_index: ''
    if ! ${unsealing.program} ${toString sealing_index} ${host_key_path}; then
      echo "endpoint: no host key for this start, no endpoint" > /dev/console
      exit 0
    fi
  '';
  early_key_text = ''
    if [ ! -e ${machine_key_path} ]; then
      ${dropbear}/bin/dropbearkey -t ed25519 -f ${host_key_path}
    elif grep -q 'BEGIN OPENSSH PRIVATE KEY' ${machine_key_path}; then
      ${dropbear}/bin/dropbearconvert openssh dropbear ${machine_key_path} ${host_key_path}
    else
      cp ${machine_key_path} ${host_key_path}
    fi
  '';
  script_header = "#!/bin/sh\n";
  lease_script = writeScript "udhcpc.script" (
    script_header
    + ''
      export PATH=${busybox}/bin
      case "$1" in
      bound | renew)
        ifconfig "$interface" "$ip" netmask "$subnet" up
        if [ -n "$router" ]; then
          route add default gw "$router" dev "$interface"
        fi
        ;;
      esac
    ''
  );
  path_line = "export PATH=${busybox}/bin\n";
  fixed_network_text =
    fixed:
    path_line
    + ''
      for interface_path in /sys/class/net/*; do
        name="''${interface_path##*/}"
        if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
          continue
        fi
        ip link set "$name" up
        ip -4 address replace ${fixed.address} dev "$name"
        ip -4 route replace default via ${fixed.gateway} dev "$name"
      done
    '';
  network_text = path_line + ''
    for interface_path in /sys/class/net/*; do
      name="''${interface_path##*/}"
      if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
        continue
      fi
      ip link set "$name" up
      udhcpc -i "$name" -b -q -t 5 -s /etc/udhcpc.script &
    done
  '';
  session_text =
    port: key_text:
    path_line
    + ''
      mkdir -p /etc/dropbear /dev/pts /root
      mount -t devpts devpts /dev/pts
    ''
    + key_text
    + ''
      tcpsvd -E 0 ${toString port} ${dropbear}/bin/dropbear -i -s -j -k -E \
        -r ${host_key_path} &
    '';
  session_end_text = ''
    killall tcpsvd
    if [ -n "$(pidof udhcpc)" ]; then
      killall udhcpc
    fi
    if [ -n "$(pidof dropbear)" ]; then
      killall dropbear
    fi
  '';
  passwd = writeText "passwd" ''
    root:x:0:0:root:/root:/bin/sh
  '';
  rescue_directory = "/etc/rescue";
  access_end_text = ''
    if [ -n "$(pidof dropbear)" ]; then
      killall dropbear
    fi
  '';
  rescue_shell = "${busybox}/bin/sh";
  rescue_passwd = writeText "rescue-passwd" ''
    root:x:0:0:root:/:${rescue_shell}
  '';
  rescue_lease_script = writeScript "rescue-lease" (
    "#!${shell} sh\n"
    + ''
      export PATH=${busybox}/bin
      case "$1" in
      bound | renew)
        ip address replace "$ip/$mask" dev "$interface"
        if [ -n "$router" ]; then
          ip route add default via "$router" dev "$interface"
        fi
        ;;
      esac
    ''
  );
  rescue_session_text =
    port: keys: host_key_source:
    path_line
    + ''
      if [ -n "$(pidof dropbear)" ]; then
        exit 0
      fi
      mkdir -p -m 0755 /etc
      mkdir -p -m 0700 ${rescue_directory}
      cp ${keys} ${rescue_directory}/authorized_keys
      chmod 0600 ${rescue_directory}/authorized_keys
      if [ ! -e /etc/passwd ]; then
        cp ${rescue_passwd} /etc/passwd
      fi
      if [ ! -e /etc/shells ] || ! grep -qx ${rescue_shell} /etc/shells; then
        echo ${rescue_shell} >> /etc/shells
      fi
      if ! ${dropbear}/bin/dropbearconvert openssh dropbear ${host_key_source} \
        ${rescue_directory}/host_key; then
        ${dropbear}/bin/dropbearkey -t ed25519 -f ${rescue_directory}/host_key
      fi
      ${dropbear}/bin/dropbear -s -D ${rescue_directory} -r ${rescue_directory}/host_key \
        -p ${toString port}
    '';
  unlock_script =
    pipe:
    writeScript "unlock" (
      script_header
      + ''
        export PATH=${busybox}/bin
        pipe=${pipe}
        if [ ! -p "$pipe" ]; then
          echo "unlock: nothing waits for a key" >&2
          exit 1
        fi
        challenge="$pipe.challenge"
        if [ -f "$challenge" ]; then
          sed 's/^/challenge: /' "$challenge"
        fi
        if [ -t 0 ]; then
          stty -echo
          printf 'Passphrase: '
        fi
        IFS= read -r phrase
        if [ -t 0 ]; then
          stty echo
          printf '\n'
        fi
        if ! printf '%s\n' "$phrase" | timeout 10 sh -c 'cat > "$1"' unlock "$pipe"; then
          echo "unlock: nothing took the key within 10 seconds" >&2
          exit 1
        fi
      ''
    );
  sealing_program =
    {
      source,
      sealing_index,
      sealing,
    }:
    writeShellApplication {
      name = "endpoint-sealing";
      runtimeInputs = [
        coreutils
        dropbear
        gnugrep
      ];
      text = ''
        if [ ! -e ${source} ]; then
          echo "error: endpoint-sealing: host key ${source} missing" >&2
          exit 1
        fi
        work=$(mktemp --directory /run/endpoint-sealing.XXXXXX)
        trap 'rm --recursive --force "$work"' EXIT
        if grep --quiet 'BEGIN OPENSSH PRIVATE KEY' ${source}; then
          dropbearconvert openssh dropbear ${source} "$work/key"
        else
          cp ${source} "$work/key"
        fi
        ${sealing.program} "$1" "$work/key" ${toString sealing_index}
      '';
    };
  host_key_program =
    source:
    writeShellApplication {
      name = "dropbear-host-key";
      runtimeInputs = [
        coreutils
        openssh
      ];
      text = ''
        source=${source}
        if [ ! -e "$source" ]; then
          mkdir --parents "$(dirname "$source")"
          ssh-keygen -q -t ed25519 -N "" -f "$source"
          chmod 0400 "$source"
        fi
      '';
    };
in
adapter {
  port = ports.system.storage.unlocking.endpoint;
  name = "dropbear";
  dependencies = {
    shells = type.map (type.adapter ports.flavors.network.remote.shell);
    connections = type.map (type.adapter ports.flavors.network.connection);
    trusted_platform_modules = type.map (
      type.adapter ports.flavors.security.trusted_platform_module
    );
  };
  settings = structure "dropbear" {
    sealing_index = structure.field type.integer { default = 20709376; };
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "early"
    "root"
    "boot"
    "probes"
  ];
  required_realizations = [ "root" ];
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      shells = attrValues dependencies.shells;
      account_keys =
        shell:
        if node.account == null then
          concatLists (attrValues shell.authorized_keys)
        else
          shell.authorized_keys.${node.account} or [ ];
      authorized_keys = unique (concatMap account_keys shells);
      keys = toFile "authorized_keys" (concatStringsSep "\n" authorized_keys + "\n");
      stated_pipe = dependencies.unlocking.pipe;
      pipe = if stated_pipe == null then "" else stated_pipe;
      fixed_addresses = filter (fixed: fixed != null) (
        map (connection: connection.wired_fixed_address) (
          attrValues dependencies.connections
        )
      );
      network_invocation = process.invocation shell [
        "sh"
        "-c"
        (
          if fixed_addresses == [ ] then
            network_text
          else
            fixed_network_text (head fixed_addresses)
        )
      ];
      session_invocation = process.invocation shell [
        "sh"
        "-c"
        (session_text node.port key_text)
      ];
      rescue_network_invocation = process.invocation shell [
        "sh"
        "-c"
        (
          if fixed_addresses == [ ] then
            replaceStrings [ "/etc/udhcpc.script" ] [ "${rescue_lease_script}" ]
              network_text
          else
            fixed_network_text (head fixed_addresses)
        )
      ];
      rescue_session_invocation = process.invocation shell [
        "sh"
        "-c"
        (rescue_session_text node.port keys host_key_source)
      ];
      access_end_invocation = process.invocation shell [
        "sh"
        "-c"
        (path_line + access_end_text)
      ];
      end_invocation = process.invocation shell [
        "sh"
        "-c"
        (path_line + session_end_text)
      ];
      host_key_source =
        if node.host_key_source == null then
          "/var/lib/dropbear/initramfs_host_key"
        else
          node.host_key_source;
      modules = attrValues dependencies.trusted_platform_modules;
      module_presence = modules != [ ];
      sealing_request = node.host_key_store == "trusted_platform_module";
      sealing_presence = sealing_request && module_presence;
      module = head modules;
      key_text =
        if sealing_presence then
          sealed_key_text module.unsealing settings.sealing_index
        else
          early_key_text;
      sealing = sealing_program {
        source = host_key_source;
        inherit (settings) sealing_index;
        inherit (module) sealing;
      };
      host_key = host_key_program host_key_source;
      host_key_invocation =
        process.invocation "${host_key}/bin/dropbear-host-key"
          [ ];
      outcome = {
        errors =
          optional (sealing_request && !module_presence) module_error
          ++ optional (stated_pipe == null) pipe_error
          ++ optional (authorized_keys == [ ]) key_error;
        interface.realization = {
          probes = [
            {
              probes = [
                {
                  name = "endpoint_host_key";
                  invocation =
                    process.invocation "${host_key_probe}/bin/endpoint-host-key-probe"
                      [
                        host_key_source
                      ];
                  expectation = "host key of the endpoint present at ${host_key_source}";
                }
              ];
            }
          ];
          early = [
            {
              modules = {
                start = [ "af_packet" ];
                demand = optionals sealing_presence module.unsealing.modules;
              };
              phases = {
                block_device = [
                  {
                    place = [ ];
                    stage = "opening";
                    invocations = [
                      network_invocation
                      session_invocation
                    ];
                  }
                ];
                completion = [ end_invocation ];
              };
              contents = [
                "${dropbear}/bin/dropbear"
                "${dropbear}/bin/dropbearconvert"
                "${dropbear}/bin/dropbearkey"
              ]
              ++ optionals sealing_presence module.unsealing.contents;
              files = [
                {
                  path = "/root/.ssh/authorized_keys";
                  source = "${keys}";
                }
                {
                  path = "/etc/passwd";
                  source = "${passwd}";
                }
                {
                  path = "/bin/sh";
                  source = shell;
                }
                {
                  path = "/etc/udhcpc.script";
                  source = "${lease_script}";
                }
                {
                  path = "/bin/unlock";
                  source = "${unlock_script pipe}";
                }
              ];
            }
          ];
          root = [
            {
              phases = {
                transition = [ host_key_invocation ];
                rescue = [
                  rescue_network_invocation
                  rescue_session_invocation
                ];
                access = [ rescue_session_invocation ];
                release = [ access_end_invocation ];
              };
            }
          ];
          boot = [
            (
              if sealing_presence then
                {
                  measured_programs = [
                    {
                      sealing = "${sealing}/bin/endpoint-sealing";
                      inherit (module.sealing) verification;
                    }
                  ];
                }
              else
                {
                  early_files = [
                    {
                      path = machine_key_path;
                      source = node.host_key_source;
                    }
                  ];
                }
            )
          ];
        };
      };
    in
    outcome;
}
