{
  core,
  grub2,
  mtools,
  packages,
  platform,
  qemu_kvm,
  stdenvNoCC,
  writeText,
  xorriso,
}: let
  inherit (platform) adapters transition_program;
  inherit (core) process;
  echo = text: process.invocation "${packages.busybox}/bin/busybox" ["echo" text];
  rest = process.invocation "${packages.busybox}/bin/busybox" ["sleep" "2147483647"];
  marker_path = "/var/lib/cymenixos-gate/rollback";
  configuration = program_services: {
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
      inherit program_services;
    };
    storage.root = adapters.file_system.ext4 {
      mount_point = "/";
      label = "root";
    };
    identity = adapters.identity.linux {host_name = "cymenixos";};
  };
  second = platform.machine (configuration [
    (adapters.program_service.plan_service {
      name = "transition_probe";
      steps = [
        (process.step "report" (echo "[TRANSITION] the transition reached generation 2") {})
        (process.step "marker_directory" (process.invocation "${packages.coreutils}/bin/mkdir" ["-p" (dirOf marker_path)]) {})
        (process.step "marker" (process.invocation "${packages.coreutils}/bin/touch" [marker_path]) {predecessors = ["marker_directory" "report"];})
        (process.step "rollback" (process.invocation "${transition_program}/bin/cymenixos" ["roll-back"]) {predecessors = ["marker"];})
      ];
      handoff = rest;
    })
  ]);
  first = platform.machine (configuration [
    (adapters.program_service.plan_service {
      name = "transition_probe";
      steps = [
        (process.step "first_pass" (process.invocation "${packages.coreutils}/bin/test" ["!" "-e" marker_path]) {})
        (process.step "switch" (process.invocation "${transition_program}/bin/cymenixos" ["switch" second.generation.path]) {predecessors = ["first_pass"];})
      ];
      handoff = rest;
      rescue = rest;
    })
    (adapters.program_service.plan_service {
      name = "rollback_witness";
      steps = [
        (process.step "marker" (process.invocation "${packages.coreutils}/bin/test" ["-e" marker_path]) {
          retry = {
            interval_milliseconds = 500;
            time_bound_milliseconds = 300000;
          };
        })
        (process.step "report" (echo "[TRANSITION] the rollback reached generation 1") {predecessors = ["marker"];})
      ];
      handoff = rest;
    })
  ]);
  machine_errors = first.errors ++ second.errors;
  disk = platform.disk_image {
    inherit (first) generation bootloader;
    label = "root";
    size = "3G";
    extra_paths = [second.generation.path];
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
  if machine_errors != []
  then throw (builtins.concatStringsSep "\n" (map core.error.description machine_errors))
  else
    stdenvNoCC.mkDerivation {
      name = "transition";
      dontUnpack = true;
      nativeBuildInputs = [qemu_kvm];
      requiredSystemFeatures = ["kvm"];
      buildPhase = ''
        cp ${disk} disk.raw
        chmod u+w disk.raw
        touch serial.log
        qemu-system-x86_64 -machine accel=kvm:tcg -m 1024 -display none -no-reboot -serial file:serial.log -drive file=disk.raw,if=virtio,format=raw -cdrom ${payload} -boot d &
        qemu=$!
        rollback_presence=absence
        for second in $(seq 240); do
          if grep --quiet "the rollback reached generation 1" serial.log; then
            rollback_presence=presence
            break
          fi
          sleep 1
        done
        if kill "$qemu"; then
          wait "$qemu" || echo "[TRANSITION] QEMU ended on its signal."
        fi
        grep "TRANSITION\|cymenixos:" serial.log || echo "[TRANSITION] the console shows no line of the transition."
        if [ "$rollback_presence" = absence ]; then
          tail --lines 60 serial.log
          echo "[TRANSITION] the machine showed no rollback within 240 seconds."
          exit 1
        fi
        if ! grep --quiet "the transition reached generation 2" serial.log; then
          echo "[TRANSITION] the machine rolled back without reaching generation 2."
          exit 1
        fi
        echo "[TRANSITION] the machine switched to generation 2 and rolled back to generation 1."
      '';
      installPhase = ''
        touch "$out"
      '';
    }
