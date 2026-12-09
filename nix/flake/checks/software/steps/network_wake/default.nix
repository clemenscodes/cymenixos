{
  eudev,
  lib,
  emulation,
  openssh,
  platform,
  forwarded_port,
  hardware_address,
}:
let
  access_key = builtins.readFile ./foreign_code/access_key.pub;
  console = lib.recursiveUpdate emulation.console_flavor {
    base.userland.adapter = "busybox";
    network = {
      connection.adapter = "udhcpc";
      remote.shell = {
        adapter = "dropbear";
        authorized_keys.root = [ access_key ];
      };
    };
  };
  rule_pattern = "(Set command: |run: ').*ethtool -s $interface_name wol g";
  wake_probe = lib.concatStringsSep " && " [
    "address_file=$(grep -l ${hardware_address} /sys/class/net/*/address)"
    "interface_name=$(basename $(dirname $address_file))"
    "rule_test=$(${eudev}/bin/udevadm test /sys/class/net/$interface_name 2>&1)"
    "printf '%s' \"$rule_test\" | grep -qE \"${rule_pattern}\""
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
{
  name = "network_wake";
  machine =
    walk_flavor:
    platform.machine {
      system = lib.recursiveUpdate emulation.system {
        hardware.network_interfaces.wired = {
          inherit hardware_address;
          wake = [ "magic_packet" ];
        };
      };
      flavors = {
        default_flavor = "console";
        console = lib.recursiveUpdate console walk_flavor;
      };
    };
  host_inputs = [
    {
      prompt = "cymenixos login:";
      command = wake_command;
    }
  ];
  success_report = "probe: wake rule applied";
  probe_bound_seconds = 120;
}
