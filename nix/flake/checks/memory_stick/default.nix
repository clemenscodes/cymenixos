{
  coreutils,
  emulation,
  gnugrep,
  OVMF,
  platform,
  qemu_kvm,
  stdenvNoCC,
}:
let
  memory_machine = platform.memory_machine {
    processor = "amd";
    authorized_keys = [ ];
    terminals = [ "ttyS0" ];
    extension.virtualization.hardware.adapter = "qemu";
  };
  memory_image = platform.disk_image (
    builtins.seq (emulation.machine_outcome memory_machine) memory_machine
  );
  stick = platform.memory_stick memory_image;
in
stdenvNoCC.mkDerivation {
  name = "memory_stick";
  dontUnpack = true;
  nativeBuildInputs = [
    coreutils
    gnugrep
    qemu_kvm
  ];
  requiredSystemFeatures = [ "kvm" ];
  buildPhase = ''
    install --mode 0644 ${stick}/stick.raw stick.raw
    touch serial.log
    qemu-system-x86_64 -machine q35,accel=kvm:tcg -cpu host -smp 4 -m 4096 \
      -bios ${OVMF.fd}/FV/OVMF.fd -display none -no-reboot \
      -serial file:serial.log \
      -device qemu-xhci,id=stick_bus \
      -drive if=none,id=stick,format=raw,file=stick.raw \
      -device usb-storage,bus=stick_bus.0,drive=stick &
    qemu=$!
    deadline=$((SECONDS + 120))
    until grep --quiet --text "It waits for cymenixos deploy over SSH as root" serial.log; do
      if [ "$SECONDS" -ge "$deadline" ] || ! kill -0 "$qemu"; then
        tail --lines 40 serial.log
        echo "error: memory_stick: the stick showed no status of the system in memory"
        exit 1
      fi
      sleep 1
    done
    kill "$qemu"
    echo "memory_stick: the stick boots the system in memory after $SECONDS seconds"
  '';
  installPhase = ''
    touch "$out"
  '';
}
