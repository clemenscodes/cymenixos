let
  inherit (builtins) concatStringsSep;
  network_group = "230.0.0.1:5555";
  network =
    device: hardware_address:
    concatStringsSep " " [
      "-netdev socket,id=network,mcast=${network_group},localaddr=127.0.0.1"
      "-device ${device},netdev=network,mac=${hardware_address}"
    ];
  card =
    file:
    concatStringsSep " " [
      "-device qemu-xhci,id=card_bus"
      "-device canokey,bus=card_bus.0,file=${file}"
    ];
  variable_firmware =
    { code, variables }:
    concatStringsSep " " [
      "-drive if=pflash,format=raw,unit=0,readonly=on,file=${code}"
      "-drive if=pflash,format=raw,unit=1,file=${variables}"
      "-action reboot=reset"
      "-boot c"
    ];
  module =
    socket:
    concatStringsSep " " [
      "-chardev socket,id=module,path=${socket}"
      "-tpmdev emulator,id=module,chardev=module"
      "-device tpm-tis,tpmdev=module"
    ];
  console =
    name:
    concatStringsSep " " [
      "-chardev socket,id=console,path=${name}.socket,server=on,wait=off,logfile=${name}.log"
      "-serial chardev:console"
    ];
  board =
    memory:
    concatStringsSep " " [
      "-machine pc,accel=kvm:tcg"
      "-global isa-fdc.fdtypeA=none"
      "-cpu host"
      "-smp 4"
      "-m ${memory}"
      "-nodefaults"
      "-vga none"
      "-display none"
    ];
in
{
  inherit
    network_group
    network
    card
    variable_firmware
    module
    console
    board
    ;
}
