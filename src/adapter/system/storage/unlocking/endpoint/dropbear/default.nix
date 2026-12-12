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
  inherit (cymenixos.linux) firmware_attempt;
  inherit (packages)
    busybox
    coreutils
    dropbear
    gawk
    gnugrep
    openssh
    tpm2-tools
    tpm2-tss
    writeScript
    writeShellApplication
    writeText
    ;
  inherit (packages.lib) optional optionals;
  shell = "${busybox}/bin/busybox";
  host_key_path = "/etc/dropbear/dropbear_ed25519_host_key";
  machine_key_path = "/etc/dropbear/machine_host_key";
  sealing_slots = 8;
  device_transmission = "${tpm2-tss}/lib/libtss2-tcti-device.so.0:/dev/tpmrm0";
  global_variable_guid = "8be4df61-93ca-11d0-aa0d-00e098032b8c";
  current_entry_file = "${firmware_attempt.directory}/BootCurrent-${global_variable_guid}";
  restart_text = ''
    variable_directory=${firmware_attempt.directory}
    if [ ! -d "$variable_directory" ]; then
      echo "endpoint: the TPM releases no host key for this start, so no endpoint starts"
      exit 0
    fi
    if ! grep -q efivarfs /proc/filesystems; then
      /sbin/modprobe efivarfs
    fi
    if ! mountpoint -q "$variable_directory"; then
      mount -t efivarfs efivarfs "$variable_directory"
    fi
    {
      printf '\007\000\000\000'
      tail -c 2 ${current_entry_file}
    } > /run/firmware_attempt
    cat /run/firmware_attempt > ${firmware_attempt.file}
    echo "endpoint: no host key for this start of the firmware, restart through GRUB"
    sync
    reboot -f
  '';
  sealed_key_text = sealing_index: ''
    exec 3>&1 4>&2 > /dev/console 2>&1
    export TPM2TOOLS_TCTI=${device_transmission}
    if [ ! -e /dev/tpmrm0 ]; then
      echo "endpoint: this machine has no TPM, so no endpoint starts"
      exit 0
    fi
    /bin/tpm2 startauthsession -S /run/sealing.trial
    /bin/tpm2 policypcr -S /run/sealing.trial -l sha256:4,9 -L /run/sealing.policy > /dev/null
    /bin/tpm2 flushcontext /run/sealing.trial
    rm -f /run/sealing.trial
    policy=$(od -A n -v -t x1 /run/sealing.policy | tr -d ' \n')
    rm -f /run/sealing.policy
    releases=$(/bin/tpm2 nvreadpublic | awk -v policy="$policy" '
      /^0x/ { handle = tolower(substr($1, 1, length($1) - 1)) }
      $1 == "size:" { size = $2 }
      $1 == "authorization" && tolower($3) == policy { print handle, size }
    ')
    slot=0
    while [ ! -e ${host_key_path} ] && [ "$slot" -lt ${toString sealing_slots} ]; do
      index=$(( ${toString sealing_index} + slot ))
      slot=$(( slot + 1 ))
      handle=$(printf '0x%x' "$index")
      size=$(echo "$releases" | awk -v handle="$handle" '$1 == handle { print $2 }')
      if [ -z "$size" ]; then
        continue
      fi
      /bin/tpm2 startauthsession --policy-session -S /run/sealing.session
      /bin/tpm2 policypcr -S /run/sealing.session -l sha256:4,9 > /dev/null
      if /bin/tpm2 nvread "$index" --size "$size" -P session:/run/sealing.session \
        -o ${host_key_path}; then
        echo "endpoint: the TPM released the host key of slot $slot"
      else
        rm -f ${host_key_path}
      fi
      /bin/tpm2 flushcontext /run/sealing.session
      rm -f /run/sealing.session
      if [ -e ${host_key_path} ]; then
        /bin/tpm2 startauthsession --policy-session -S /run/sealing.session
        /bin/tpm2 policypcr -S /run/sealing.session -l sha256:4,9 > /dev/null
        if ! /bin/tpm2 nvreadlock "$index" -P session:/run/sealing.session; then
          echo "endpoint: the TPM keeps slot $slot readable until the next start"
        fi
        /bin/tpm2 flushcontext /run/sealing.session
        rm -f /run/sealing.session
      fi
    done
    if [ ! -e ${host_key_path} ]; then
      if grep -q "BOOT_IMAGE=" /proc/cmdline; then
        echo "endpoint: the TPM releases no host key for this start, so no endpoint starts"
        exit 0
      fi
      ${restart_text}
    fi
    exec 1>&3 2>&4 3>&- 4>&-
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
    if [ -n "$(pidof dropbear)" ]; then
      killall dropbear
    fi
    for interface_path in /sys/class/net/*; do
      name="''${interface_path##*/}"
      if [ "$name" = lo ] || [ -e "$interface_path/wireless" ]; then
        continue
      fi
      ip address flush dev "$name"
      ip link set "$name" down
    done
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
  sealing_program =
    {
      source,
      sealing_index,
    }:
    writeShellApplication {
      name = "endpoint-sealing";
      runtimeInputs = [
        coreutils
        dropbear
        gawk
        gnugrep
        tpm2-tools
      ];
      text = ''
        export TPM2TOOLS_TCTI=${device_transmission}
        if [ ! -e /dev/tpmrm0 ]; then
          echo "endpoint-sealing: no TPM, so no start of this machine has an endpoint"
          exit 0
        fi
        if [ ! -e ${source} ]; then
          echo "endpoint-sealing: the host key ${source} is missing, so nothing is sealed" >&2
          exit 1
        fi
        work=$(mktemp --directory /run/endpoint-sealing.XXXXXX)
        trap 'rm --recursive --force "$work"' EXIT
        if grep --quiet 'BEGIN OPENSSH PRIVATE KEY' ${source}; then
          dropbearconvert openssh dropbear ${source} "$work/key"
        else
          cp ${source} "$work/key"
        fi
        "$1" > "$work/measurements"
        handles=$(tpm2_getcap handles-nv-index | tr '[:upper:]' '[:lower:]')
        slot_release() {
          local index=$(( ${toString sealing_index} + $1 ))
          if grep --quiet --word-regexp "$(printf '0x%x' "$index")" <<< "$handles"; then
            tpm2_nvundefine --hierarchy o "$index"
          fi
        }
        slot=0
        while read -r pcr4 pcr9 kernel; do
          if [ "$slot" -ge ${toString sealing_slots} ]; then
            echo "endpoint-sealing: only the first ${toString sealing_slots} entries are sealed"
            break
          fi
          index=$(( ${toString sealing_index} + slot ))
          slot_release "$slot"
          printf '%s%s' "$pcr4" "$pcr9" | tr a-f A-F | basenc --base16 --decode > "$work/values"
          tpm2_createpolicy --policy-pcr --pcr-list sha256:4,9 --pcr "$work/values" \
            --policy "$work/policy" > /dev/null
          tpm2_nvdefine "$index" --hierarchy o --size "$(stat --format %s "$work/key")" \
            --attributes "ownerwrite|policyread|read_stclear" --policy "$work/policy"
          tpm2_nvwrite "$index" --hierarchy o --input "$work/key"
          echo "endpoint-sealing: slot $slot seals the host key for $kernel"
          slot=$(( slot + 1 ))
        done < "$work/measurements"
        while [ "$slot" -lt ${toString sealing_slots} ]; do
          slot_release "$slot"
          slot=$(( slot + 1 ))
        done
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
        (session_text node.port key_text)
      ]) { predecessors = [ "endpoint network" ]; };
      end_step = process.step "endpoint end" (process.invocation shell [
        "sh"
        "-c"
        (path_line + session_end_text)
      ]) { };
      sealing_presence = node.host_key_store == "trusted_platform_module";
      key_text =
        if sealing_presence then sealed_key_text node.sealing_index else early_key_text;
      sealing = sealing_program {
        source = node.host_key_source;
        inherit (node) sealing_index;
      };
      host_key = host_key_program node.host_key_source;
      host_key_step =
        process.step "endpoint host key"
          (process.invocation "${host_key}/bin/dropbear-host-key" [ ])
          {
            predecessors = [ "activation" ];
          };
      outcome = {
        contributions = [
          (contribution ports.flavors.startup.initramfs {
            modules = {
              start = [ "af_packet" ];
              demand = optional sealing_presence "efivarfs";
            };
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
            ]
            ++ optionals sealing_presence [
              "${tpm2-tools}/bin/.tpm2-wrapped"
              "${tpm2-tss}/lib/libtss2-tcti-device.so.0"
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
            ]
            ++ optional sealing_presence {
              path = "/bin/tpm2";
              source = "${tpm2-tools}/bin/.tpm2-wrapped";
            };
          })
          (contribution ports.flavors.base.hierarchy {
            steps.transition = [ host_key_step ];
          })
          (contribution ports.system.startup.bootloader (
            if sealing_presence then
              { measured_programs = [ "${sealing}/bin/endpoint-sealing" ]; }
            else
              {
                early_files = [
                  {
                    path = machine_key_path;
                    source = node.host_key_source;
                  }
                ];
              }
          ))
        ];
      };
    in
    outcome;
}
