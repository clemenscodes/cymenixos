{
  busybox,
  coreutils,
  erofs-utils,
  getent,
  gnugrep,
  gnused,
  gnutar,
  iproute2,
  lib,
  libfido2,
  nix,
  OVMF,
  openssh,
  socat,
  stdenvNoCC,
  swtpm,
  util-linux,
  writeShellApplication,
  core,
  machine_value,
  disk_setup,
  closure_room,
  system,
  console_flavor,
  report_program,
  rest_invocation,
  card_emulator,
  progress_bound,
}:
let
  inherit (builtins)
    concatStringsSep
    readFile
    ;
  inherit (lib)
    concatMapStringsSep
    escapeShellArg
    getExe
    optionalString
    recursiveUpdate
    removeSuffix
    ;
  inherit (core) process;
  arguments = import ./arguments;
  activation_report = "cymenixos: activated ";
  installation_report = "cymenixos: deployment: installed";
  pinentry_report = "pinentry: request";
  touch_report = "touch the card";
  window_report = "pinentry: window";
  overlap_report = "pinentry: two windows at once";
  deployment_report = "deployer: deployment ended";
  deployer_address = "10.0.2.2/24";
  deployer_hardware_address = "52:54:00:00:00:02";
  flake_location = "/var/lib/rehearsal/flake";
  access_key = stdenvNoCC.mkDerivation {
    name = "rehearsal-access-key";
    dontUnpack = true;
    nativeBuildInputs = [ openssh ];
    buildPhase = ''
      ssh-keygen -q -t ed25519 -N "" -C rehearsal -f access_key
    '';
    installPhase = ''
      install -D --mode 0444 access_key "$out/access_key"
      install -D --mode 0444 access_key.pub "$out/access_key.pub"
    '';
  };
  access_public_key = removeSuffix "\n" (readFile "${access_key}/access_key.pub");
  measuring_firmware = OVMF.override { tpmSupport = true; };
  firmware_code = "${measuring_firmware.fd}/FV/OVMF_CODE.fd";
  firmware_variables = "${measuring_firmware.fd}/FV/OVMF_VARS.fd";
  gate =
    {
      name,
      report_tag,
      installer,
      installer_roots,
      target,
      blank_disks,
      passphrase,
      passphrase_prompts,
      host_name,
      flake_attribute,
      account,
      memory,
      hardware_address,
      success_report,
      prerequisite_reports,
      target_error_reports,
      installer_error_reports,
      deployer_error_reports,
    }:
    let
      inherit (target) generation;
      deployment_roots = [
        generation
        generation.closure
        generation.memory_image
      ];
      flake_reference = "${flake_location}#${flake_attribute}";
      build_program = writeShellApplication {
        name = "nom";
        runtimeInputs = [ coreutils ];
        text = ''
          reference="$2"
          link=""
          previous_argument=""
          for build_argument in "$@"; do
            if [ "$previous_argument" = "--out-link" ]; then
              link="$build_argument"
            fi
            previous_argument="$build_argument"
          done
          if [ "$reference" = ${escapeShellArg flake_reference} ]; then
            store_name=${baseNameOf generation}
          elif [ "$reference" = ${escapeShellArg "${flake_reference}.closure"} ]; then
            store_name=${baseNameOf generation.closure}
          elif [ "$reference" = ${escapeShellArg "${flake_reference}.memory_image"} ]; then
            store_name=${baseNameOf generation.memory_image}
          else
            echo "error: nom: $reference is no output of the rehearsal" >&2
            exit 1
          fi
          ln --symbolic "${builtins.storeDir}/$store_name" "$link"
          echo "nom: $reference from the store of the deployer" >&2
        '';
      };
      request_pinentry = writeShellApplication {
        name = "request-pinentry";
        text = ''
          echo "OK pinentry of the rehearsal"
          description=""
          window_directory="''${TMPDIR:-/tmp}/rehearsal-windows"
          mkdir --parents "$window_directory"
          while IFS= read -r request_line; do
            if [ "''${request_line%% *}" = SETDESC ]; then
              description="''${request_line#SETDESC }"
              echo "OK"
            elif [ "$request_line" = GETPIN ]; then
              open_windows=("$window_directory"/*)
              if [ -e "''${open_windows[0]}" ]; then
                echo "${overlap_report} $description" >&2
                echo "ERR 83886179 ${overlap_report}"
                continue
              fi
              echo "${pinentry_report} $description" >&2
              printf 'D %s\nOK\n' ${escapeShellArg passphrase}
            elif [ "$request_line" = MESSAGE ]; then
              echo "${window_report} $description" >&2
              window_marker="$window_directory/$$"
              : > "$window_marker"
              trap 'rm --force "$window_marker"; exit 0' TERM INT HUP
              while :; do
                sleep 1
              done
            elif [ "$request_line" = BYE ]; then
              echo "OK"
              exit 0
            else
              echo "OK"
            fi
          done
        '';
      };
      deployment_programs = [
        build_program
        coreutils
        getent
        gnutar
        iproute2
        libfido2
        nix
        openssh
        util-linux
      ];
      deployment_terminal = writeShellApplication {
        name = "deployment-terminal";
        runtimeInputs = deployment_programs;
        text = ''
          exec cymenixos deploy ${host_name} \
            --flake ${flake_reference} --account ${account}
        '';
      };
      terminal_command = "${stdenvNoCC.shell} --login -c ${getExe deployment_terminal}";
      deployment_program = writeShellApplication {
        name = "deployment-rehearsal";
        runtimeInputs = deployment_programs;
        text = ''
          report() {
            ${report_program} "deployer: $1"
          }
          error_report() {
            ${report_program} "error: deployer: $1"
            exit 1
          }
          interface_name=""
          for interface_path in /sys/class/net/*; do
            if [ "''${interface_path##*/}" != lo ]; then
              interface_name="''${interface_path##*/}"
            fi
          done
          if [ -z "$interface_name" ]; then
            error_report "no network interface"
          fi
          ip link set "$interface_name" up
          ip address add ${deployer_address} dev "$interface_name"
          printf '%s\n' "start 10.0.2.100" "end 10.0.2.200" \
            "interface $interface_name" "lease_file /run/udhcpd.leases" \
            "option subnet 255.255.255.0" > /run/udhcpd.conf
          touch /run/udhcpd.leases
          ${busybox}/bin/udhcpd -f /run/udhcpd.conf &
          mkdir --parents ${flake_location}
          install --directory --mode 0700 /root/.ssh /run/user/0
          install --mode 0600 ${access_key}/access_key /root/.ssh/id_ed25519
          printf '%s\n' "Host *" "  StrictHostKeyChecking accept-new" \
            > /root/.ssh/config
          report "network up on $interface_name"
          resolution_attempt=0
          until getent hosts ${host_name} > /dev/null; do
            resolution_attempt=$((resolution_attempt + 1))
            if [ "$resolution_attempt" -ge 240 ]; then
              error_report "${host_name} never resolved"
            fi
            sleep 0.5
          done
          report "${host_name} resolved to $(getent hosts ${host_name})"
          stty raw -echo < /dev/ttyS0
          export XDG_RUNTIME_DIR=/run/user/0
          export PINENTRY_PROGRAM=${getExe request_pinentry}
          export SHELL=${stdenvNoCC.shell}
          if script --quiet --flush --return \
            --command ${escapeShellArg terminal_command} /dev/null \
            < /dev/ttyS0 > /dev/ttyS0 2>&1; then
            report "deployment ended (status 0)"
          else
            deployment_status=$?
            error_report "deployment ended (status $deployment_status)"
          fi
        '';
      };
      deployment_invocation = process.invocation (getExe deployment_program) [ ];
      deployer_flavor = recursiveUpdate (removeAttrs console_flavor [ "session" ]) {
        identity.host_name.name = "deployer";
        base.name_service.cache.adapter = "nsncd";
        security = {
          authorization.adapter = "polkit";
          tokens = {
            hardware_token = {
              adapter = [ "yubikey" ];
              adapters.yubikey.notifications = false;
            };
            smart_card.adapter = "pcscd";
          };
        };
        applications.keys = {
          card.adapter = [ "p11_kit" ];
          agent.adapter = [ "gnupg" ];
        };
        network.names.discovery = {
          adapter = "avahi";
          publications = [ "addresses" ];
        };
        services = {
          message_bus.adapter = "dbus";
          programs.deployment = {
            adapter = "shell";
            output = "console";
            invocations = [ deployment_invocation ];
            handoff = rest_invocation;
            rescue = rest_invocation;
          };
        };
      };
      deployer = machine_value {
        system = system // {
          storage = removeAttrs system.storage [ "shares" ];
        };
        flavors = {
          default_flavor = "console";
          console = deployer_flavor;
        };
      };
      kernel_start =
        machine:
        let
          start_flavor = machine.flavors.${machine.default_flavor};
          inherit (machine.outcome.interfaces."system.storage.disks") early_archive;
          early_archive_presence = early_archive != null;
          initial_ramdisk =
            if early_archive_presence then "initrd.img" else start_flavor.initramfs;
          command_line = concatStringsSep " " start_flavor.parameters;
        in
        {
          commands = optionalString early_archive_presence ''
            cat ${early_archive} ${start_flavor.initramfs} > ${initial_ramdisk}
          '';
          arguments = concatStringsSep " " [
            "-kernel ${start_flavor.kernel}"
            "-initrd ${initial_ramdisk}"
            "-append '${command_line}'"
          ];
        };
      setup =
        {
          machine,
          setup_blank_disks,
          store_supply,
          closure_roots,
        }:
        disk_setup {
          inherit
            machine
            closure_room
            report_tag
            store_supply
            closure_roots
            ;
          board = "pc";
          disk_bus = "virtio";
          disk_size = null;
          disk_passphrase = null;
          root_preparation = null;
          blank_disks = setup_blank_disks;
        };
      installer_setup = setup {
        machine = installer;
        setup_blank_disks = blank_disks;
        store_supply = "image";
        closure_roots = installer_roots;
      };
      deployer_setup = setup {
        machine = deployer;
        setup_blank_disks = [ ];
        store_supply = "closure";
        closure_roots = deployment_roots;
      };
      installer_start = kernel_start installer;
      deployer_start = kernel_start deployer;
      words = concatStringsSep " ";
      installer_arguments = words (
        [
          (arguments.board "4096")
          "-no-reboot"
          installer_start.arguments
          (arguments.card "target_card.state")
          (arguments.console "installer")
        ]
        ++ installer_setup.gate_device_arguments
        ++ installer_setup.blank_controller_arguments
        ++ map installer_setup.blank_drive_arguments blank_disks
      );
      target_arguments = words (
        [
          (arguments.board memory)
          (arguments.variable_firmware {
            code = firmware_code;
            variables = "target_variables.fd";
          })
          (arguments.module "module.socket")
          (arguments.card "target_card.state")
          (arguments.network "rtl8139" hardware_address)
          (arguments.console "target")
        ]
        ++ installer_setup.blank_device_arguments
      );
      deployer_arguments = words (
        [
          (arguments.board "2048")
          "-no-reboot"
          deployer_start.arguments
          (arguments.card "deployer_card.state")
          (arguments.network "virtio-net-pci" deployer_hardware_address)
          (arguments.console "deployer")
        ]
        ++ deployer_setup.gate_device_arguments
      );
      blank_file_command = blank_disk: ''
        truncate --size ${blank_disk.size} ${blank_disk.role}.raw
      '';
      pattern = concatStringsSep "|";
      quoted_reports = concatMapStringsSep " " escapeShellArg;
    in
    stdenvNoCC.mkDerivation {
      inherit name;
      dontUnpack = true;
      nativeBuildInputs = [
        card_emulator
        erofs-utils
        gnugrep
        gnused
        socat
        swtpm
      ];
      requiredSystemFeatures = [ "kvm" ];
      buildPhase = ''
        source ${progress_bound}
        format_seconds() {
          tenths=$((($1 + 50) / 100))
          printf '%d.%ds' "$((tenths / 10))" "$((tenths % 10))"
        }
        elapsed_text() {
          format_seconds $((($(date +%s%N) - $1) / 1000000))
        }
        report() {
          echo "${report_tag}: $1"
        }
        console_text() {
          tr --delete '\r\000' < "$1" | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g'
        }
        line_count() {
          awk -v text="$1" 'index($0, text) { count++ } END { print count + 0 }' "$2"
        }
        stream_console() {
          touch "$1.log"
          tail --follow=name --lines=+1 "$1.log" |
            sed --unbuffered 's/[\r\x00]//g; s/\x1b\[[0-9;?]*[A-Za-z]//g' |
            sed --unbuffered "s|^|${report_tag}: $2: |" &
        }
        console_names=(installer target deployer/deployer)
        declare -A error_patterns=(
          [installer]=${escapeShellArg (pattern installer_error_reports)}
          [target]=${escapeShellArg (pattern target_error_reports)}
          [deployer/deployer]=${escapeShellArg (pattern deployer_error_reports)}
        )
        declare -A processes=()
        stop_machines() {
          for machine_name in "''${!processes[@]}"; do
            if kill -0 "''${processes[$machine_name]}"; then
              kill "''${processes[$machine_name]}"
            fi
          done
        }
        error_end() {
          stop_machines
          for console_name in "''${console_names[@]}"; do
            if [ -s "$console_name.log" ]; then
              echo "${report_tag}: last lines of $console_name:"
              console_text "$console_name.log" | sed '/^[[:space:]]*$/d' |
                tail --lines 40
            fi
          done
          echo "error: ${report_tag}: $1"
          exit 1
        }
        check_consoles() {
          for console_name in "''${console_names[@]}"; do
            if [ -s "$console_name.log" ]; then
              error_line=$(console_text "$console_name.log" |
                error_pattern="''${error_patterns[$console_name]}" \
                  awk '$0 ~ ENVIRON["error_pattern"] { print; exit }')
              if [ -n "$error_line" ]; then
                error_end "$console_name: $error_line"
              fi
            fi
          done
          for machine_name in "''${!processes[@]}"; do
            if ! kill -0 "''${processes[$machine_name]}"; then
              error_end "qemu of the $machine_name ended"
            fi
          done
        }
        type_text() {
          input_text="$2"$'\r'
          for ((position = 0; position < ''${#input_text}; position++)); do
            printf '%s' "''${input_text:position:1}"
            sleep 0.02
          done | socat -u - "UNIX-CONNECT:$1"
        }
        prompt_inputs=0
        type_passphrase() {
          for prompt in ${quoted_reports passphrase_prompts}; do
            if grep --quiet --text --fixed-strings -- "$prompt" target.log; then
              type_text target.socket ${escapeShellArg passphrase}
              report "target: passphrase typed"
              prompt_inputs=0
              return
            fi
          done
        }
        await_report() {
          await_console="$1"
          await_text="$2"
          await_bound="$3"
          await_line="''${4:-1}"
          await_start=$(date +%s%N)
          bound_start "''${processes[''${await_console##*/}]}" "$((await_bound * 1000))"
          until tail --lines +"$await_line" "$await_console.log" |
            grep --quiet --text --fixed-strings -- "$await_text"; do
            check_consoles
            if [ "$prompt_inputs" = 1 ]; then
              type_passphrase
            fi
            if bound_passed; then
              await_time=$(elapsed_text "$await_start")
              await_limit="limit ''${await_bound}s, $bound_reason"
              error_end "$await_console: no '$await_text' after $await_time ($await_limit)"
            fi
            sleep 0.05
          done
          report "$await_console: '$await_text' after $(elapsed_text "$await_start")"
        }
        stream_console installer installer
        stream_console target target
        mkdir deployer
        stream_console deployer/deployer deployer
        ${installer_setup.write_commands}${installer_setup.store_commands}
        ${installer_start.commands}${
          concatMapStringsSep "" blank_file_command blank_disks
        }
        qemu-system-x86_64 ${installer_arguments} &
        processes[installer]=$!
        await_report installer "probe: installed" 3600
        kill "''${processes[installer]}"
        if wait "''${processes[installer]}"; then
          installer_status=0
        else
          installer_status=$?
        fi
        unset 'processes[installer]'
        report "old generation installed, installer ended (status $installer_status)"
        (
          cd deployer
          ${deployer_setup.write_commands}${deployer_setup.store_commands}
          ${deployer_start.commands}
        )
        install --mode 0644 ${firmware_variables} target_variables.fd
        mkdir module_state
        swtpm socket --tpm2 --tpmstate dir=module_state \
          --ctrl type=unixio,path=module.socket --flags startup-clear &
        until [ -S module.socket ]; do
          sleep 0.05
        done
        qemu-system-x86_64 ${target_arguments} &
        processes[target]=$!
        prompt_inputs=1
        await_report target ${escapeShellArg activation_report} 20
        (
          cd deployer
          exec qemu-system-x86_64 ${deployer_arguments}
        ) &
        processes[deployer]=$!
        await_report deployer/deployer ${escapeShellArg installation_report} 3600
        installation_line=$(wc --lines < target.log)
        await_report target ${escapeShellArg activation_report} 600 "$installation_line"
        type_text deployer/deployer.socket exit
        for success_text in ${
          quoted_reports (prerequisite_reports ++ [ success_report ])
        }; do
          await_report target "$success_text" 600 "$installation_line"
        done
        unset 'processes[target]'
        await_report deployer/deployer ${escapeShellArg deployment_report} 300
        stop_machines
        for disk_file in ./*.raw deployer/*.raw; do
          if [ -e "$disk_file" ]; then
            report "$(du --human-readable "$disk_file")"
          fi
        done
        console_text deployer/deployer.log |
          sed --quiet "/${installation_report}/,\$p" > unlock.txt
        pinentry_count=$(line_count ${escapeShellArg pinentry_report} unlock.txt)
        touch_count=$(line_count ${escapeShellArg touch_report} unlock.txt)
        window_count=$(line_count ${escapeShellArg window_report} unlock.txt)
        awk -v text=${escapeShellArg pinentry_report} 'index($0, text)' unlock.txt \
          > requests.txt
        pin_count=$(line_count PIN requests.txt)
        report "unlock: $pinentry_count pinentry, $touch_count touches," \
          "$window_count windows, $pin_count PINs"
        if [ "$pinentry_count" != 1 ] || [ "$touch_count" != 1 ] ||
          [ "$pin_count" != 0 ] || [ "$window_count" != 1 ]; then
          error_end "the start asks for more than the passphrase and one touch in its window"
        fi
        if console_text deployer/deployer.log |
          grep --quiet --text --fixed-strings ${escapeShellArg overlap_report}; then
          error_end "a PIN was asked while a window of a card was open"
        fi
        for console_name in "''${console_names[@]}"; do
          if grep --quiet --text --fixed-strings ${escapeShellArg passphrase} \
            "$console_name.log"; then
            error_end "$console_name shows the passphrase"
          fi
        done
      '';
      installPhase = ''
        touch "$out"
      '';
    };
in
{
  inherit
    arguments
    access_public_key
    gate
    ;
}
