{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep toString;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    ;
  inherit (packages)
    busybox
    coreutils
    dropbear
    openssh
    writeScript
    writeShellApplication
    writeText
    ;
  shell = "${busybox}/bin/busybox";
  host_key_path = "/etc/dropbear/dropbear_ed25519_host_key";
  machine_key_path = "/etc/dropbear/machine_host_key";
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
  network_text = path_line + ''
    for interface_path in /sys/class/net/*; do
      name="''${interface_path##*/}"
      if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
        continue
      fi
      ip link set "$name" up
      udhcpc -i "$name" -n -q -t 5 -s /etc/udhcpc.script || true
    done
  '';
  session_text =
    port:
    path_line
    + ''
      mkdir -p /etc/dropbear /dev/pts /root
      mount -t devpts devpts /dev/pts
      if [ ! -e ${machine_key_path} ]; then
        ${dropbear}/bin/dropbearkey -t ed25519 -f ${host_key_path}
      elif grep -q 'BEGIN OPENSSH PRIVATE KEY' ${machine_key_path}; then
        ${dropbear}/bin/dropbearconvert openssh dropbear ${machine_key_path} ${host_key_path}
      else
        cp ${machine_key_path} ${host_key_path}
      fi
      tcpsvd -E 0 ${toString port} ${dropbear}/bin/dropbear -i -s -j -k -E &
    '';
  session_end_text = ''
    killall tcpsvd
    if [ -n "$(pidof dropbear)" ]; then
      killall dropbear
    fi
  '';
  passwd = writeText "passwd" ''
    root:x:0:0:root:/root:/bin/sh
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
        printf '%s\n' "$phrase" > "$pipe"
      ''
    );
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
  receivers = [
    ports.flavors.startup.initramfs
    ports.system.startup.bootloader
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, dependencies, ... }:
    let
      keys = writeText "authorized_keys" (
        concatStringsSep "\n" node.authorized_keys + "\n"
      );
      pipe = dependencies.unlocking.pipe or "/run/cymenixos/unlocking";
      network_step = process.step "endpoint network" (process.invocation shell [
        "sh"
        "-c"
        network_text
      ]) { predecessors = [ "device_preparation" ]; };
      session_step = process.step "endpoint session" (process.invocation shell [
        "sh"
        "-c"
        (session_text node.port)
      ]) { predecessors = [ "endpoint network" ]; };
      end_step = process.step "endpoint end" (process.invocation shell [
        "sh"
        "-c"
        (path_line + session_end_text)
      ]) { };
      host_key = host_key_program node.host_key_source;
      host_key_step =
        process.step "endpoint host key"
          (process.invocation "${host_key}/bin/dropbear-host-key" [ ])
          {
            predecessors = [ "activation" ];
          };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.initramfs {
          modules.start = [ "af_packet" ];
          steps = {
            console = [
              network_step
              session_step
            ];
            completion = [ end_step ];
          };
          contents = [
            "${dropbear}/bin/dropbear"
            "${dropbear}/bin/dropbearconvert"
            "${dropbear}/bin/dropbearkey"
          ];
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
        })
        (contribution ports.system.startup.bootloader {
          early_files = [
            {
              path = machine_key_path;
              source = node.host_key_source;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          steps.transition = [ host_key_step ];
        })
      ];
    };
}
