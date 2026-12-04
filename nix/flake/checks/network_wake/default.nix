{
  eudev,
  lib,
  machine_run,
  openssh,
  platform,
}:
let
  forwarded_port = "2222";
  hardware_address = "52:54:00:12:34:56";
  access_key = builtins.readFile ./foreign_code/access_key.pub;
  console = lib.recursiveUpdate machine_run.console_flavor {
    base.userland.adapter = "busybox";
    network = {
      connection.adapter = "udhcpc";
      remote.shell = {
        adapter = "dropbear";
        authorized_keys.root = [ access_key ];
      };
    };
  };
  machine = platform.machine {
    system = lib.recursiveUpdate machine_run.system {
      hardware.network_interfaces.wired = {
        inherit hardware_address;
        wake = [ "magic_packet" ];
      };
    };
    flavors = {
      default_flavor = "console";
      inherit console;
    };
  };
  wake_probe = lib.concatStringsSep " && " [
    "address_file=$(grep -l ${hardware_address} /sys/class/net/*/address)"
    "interface_name=$(basename $(dirname $address_file))"
    "rule_test=$(${eudev}/bin/udevadm test /sys/class/net/$interface_name 2>&1)"
    "printf '%s' \"$rule_test\" | grep -q \"Set command: .*ethtool -s $interface_name wol g\""
    "echo probe: wake rule applied > /dev/ttyS0"
  ];
  wake_command = ''
    install --mode 0600 ${./foreign_code/access_key} access_key
    attempt=0
    until ${openssh}/bin/ssh -i "$PWD/access_key" -p ${forwarded_port} \
      -o StrictHostKeyChecking=no -o UserKnownHostsFile=wake_hosts -o ConnectTimeout=5 \
      root@127.0.0.1 ${lib.escapeShellArg wake_probe}; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 30 ]; then
        exit 1
      fi
      sleep 2
    done
  '';
in
machine_run.gate {
  name = "network_wake";
  inherit machine;
  report_tag = "network_wake";
  display_arguments = lib.concatStringsSep " " [
    "-netdev user,id=network,hostfwd=tcp:127.0.0.1:${forwarded_port}-:22"
    "-device e1000,netdev=network,mac=${hardware_address}"
  ];
  host_inputs = [
    {
      prompt = "cymenixos login:";
      command = wake_command;
    }
  ];
  boot_report = "cymenixos login:";
  success_report = "probe: wake rule applied";
  probe_bound_seconds = 120;
}
