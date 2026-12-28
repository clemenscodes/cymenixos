_:
let
  inherit (builtins)
    elem
    filter
    fromJSON
    head
    match
    split
    ;
  arguments = import ../arguments;
  words = text: filter (word: word != "" && word != [ ]) (split " " text);
  group_octet = fromJSON (head (match "([0-9]+)\\..*" arguments.network_group));
  target_network = arguments.network "rtl8139" "52:54:00:00:00:01";
  deployer_network = arguments.network "virtio-net-pci" "52:54:00:00:00:02";
  network_word =
    text: head (filter (word: match "socket,.*" word != null) (words text));
  firmware = arguments.variable_firmware {
    code = "code.fd";
    variables = "variables.fd";
  };
in
[
  {
    name = "both machines join the same multicast group on the loopback of the build";
    outcome = network_word target_network == network_word deployer_network;
    expectation = true;
  }
  {
    name = "the network of a machine is a socket of multicast bound to the loopback";
    outcome = network_word target_network;
    expectation = "socket,id=network,mcast=230.0.0.1:5555,localaddr=127.0.0.1";
  }
  {
    name = "the group of the network is an address of multicast";
    outcome = group_octet >= 224 && group_octet <= 239;
    expectation = true;
  }
  {
    name = "every machine retains its own hardware address on the network";
    outcome = elem "virtio-net-pci,netdev=network,mac=52:54:00:00:00:02" (
      words deployer_network
    );
    expectation = true;
  }
  {
    name = "a card retains its store in the file it names behind a controller of xHCI";
    outcome = words (arguments.card "deployer_card.state");
    expectation = [
      "-device"
      "qemu-xhci,id=card_bus"
      "-device"
      "canokey,bus=card_bus.0,file=deployer_card.state"
    ];
  }
  {
    name = "a reset of the target restarts it in location with the variables of its firmware";
    outcome = words firmware;
    expectation = [
      "-drive"
      "if=pflash,format=raw,unit=0,readonly=on,file=code.fd"
      "-drive"
      "if=pflash,format=raw,unit=1,file=variables.fd"
      "-action"
      "reboot=reset"
      "-boot"
      "c"
    ];
  }
  {
    name = "the console of a machine logs to the file of its name";
    outcome = elem "socket,id=console,path=target.socket,server=on,wait=off,logfile=target.log" (
      words (arguments.console "target")
    );
    expectation = true;
  }
  {
    name = "the module of the target reaches swtpm through the socket it names";
    outcome = words (arguments.module "module.socket");
    expectation = [
      "-chardev"
      "socket,id=module,path=module.socket"
      "-tpmdev"
      "emulator,id=module,chardev=module"
      "-device"
      "tpm-tis,tpmdev=module"
    ];
  }
]
