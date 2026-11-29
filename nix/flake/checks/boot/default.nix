{
  core,
  grub2,
  mtools,
  platform,
  qemu_kvm,
  stdenvNoCC,
  writeText,
  xorriso,
}: let
  inherit (platform) adapters;
  machine = platform.machine {
    hardware = {
      firmware = "libreboot";
      model = adapters.hardware_model.qemu {};
    };
    startup = {
      bootloader = adapters.bootloader.grub_libreboot {menu_timeout = 1;};
      kernel = adapters.kernel.linux {};
      initramfs = adapters.initramfs.cpio {};
    };
    services = {
      service_manager = adapters.service_manager.runit {};
      terminal_login = adapters.terminal_login.agetty {terminals = ["ttyS0"];};
      device_manager = adapters.device_manager.eudev {};
    };
    storage.root = adapters.file_system.ext4 {
      mount_point = "/";
      label = "root";
    };
    identity = adapters.identity.linux {host_name = "cymenixos";};
  };
  disk = platform.disk_image {
    inherit (machine) generation bootloader;
    label = "root";
    size = "2G";
  };
  payload_menu = writeText "payload.cfg" ''
    serial --unit=0 --speed=115200
    terminal_input serial
    terminal_output serial
    set root=(hd0)
    configfile /boot/grub/grub.cfg
  '';
  payload = stdenvNoCC.mkDerivation {
    name = "payload.iso";
    dontUnpack = true;
    nativeBuildInputs = [grub2 mtools xorriso];
    buildPhase = ''
      mkdir -p iso/boot/grub
      cp ${payload_menu} iso/boot/grub/grub.cfg
      grub-mkrescue --output payload.iso iso
    '';
    installPhase = ''
      cp payload.iso "$out"
    '';
  };
in
  if machine.errors != []
  then throw (builtins.concatStringsSep "\n" (map core.error.description machine.errors))
  else
    stdenvNoCC.mkDerivation {
      name = "boot";
      dontUnpack = true;
      nativeBuildInputs = [qemu_kvm];
      requiredSystemFeatures = ["kvm"];
      buildPhase = ''
        cp ${disk} disk.raw
        chmod u+w disk.raw
        touch serial.log
        qemu-system-x86_64 -machine accel=kvm:tcg -m 1024 -display none -no-reboot -serial file:serial.log -drive file=disk.raw,if=virtio,format=raw -cdrom ${payload} -boot d &
        qemu=$!
        login_presence=absence
        for second in $(seq 120); do
          if grep --quiet "cymenixos login:" serial.log; then
            login_presence=presence
            break
          fi
          sleep 1
        done
        if kill "$qemu"; then
          wait "$qemu" || echo "[BOOT] QEMU ended on its signal."
        fi
        if [ "$login_presence" = absence ]; then
          tail --lines 60 serial.log
          echo "[BOOT] the machine reached no login prompt within 120 seconds."
          exit 1
        fi
        echo "[BOOT] the machine reached the login prompt."
      '';
      installPhase = ''
        touch "$out"
      '';
    }
