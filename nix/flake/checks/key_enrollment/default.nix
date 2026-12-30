{
  OVMF,
  busybox,
  callPackage,
  coreutils,
  cpio,
  dosfstools,
  efibootmgr,
  efitools,
  emptyDirectory,
  enrollment_program,
  gptfdisk,
  grub2_efi,
  kmod,
  lib,
  linux_latest,
  makeInitrd,
  makeModulesClosure,
  mtools,
  openssl,
  python3,
  qemu_kvm,
  repository_path,
  sbsigntool,
  stdenv,
  swtpm,
  writeShellScript,
}:
let
  inherit (lib) getExe getOutput makeBinPath;
  packages_path = "src/adapter/system/platform/linux/packages/foreign_code";
  listed_grub = grub2_efi.overrideAttrs (attributes: {
    patches = (attributes.patches or [ ]) ++ [
      (repository_path "${packages_path}/grub-start-list.patch")
    ];
  });
  core_image =
    callPackage
      (repository_path "src/adapter/system/startup/bootloader/grub/core_image")
      {
        grub = listed_grub;
        menu_search_path = "/grub/grub.cfg";
        format = "x86_64-efi";
        firmware_verification = true;
        start_list = true;
        platform_modules = [ "serial" ];
      };
  variable_modules = makeModulesClosure {
    kernel = getOutput "modules" linux_latest;
    firmware = emptyDirectory;
    rootModules = [
      "efivarfs"
      "virtio_blk"
      "virtio_pci"
    ];
  };
  restart_program =
    callPackage (repository_path "modules/gaming/fortnite/key-enrollment.nix")
      {
        startEntry = "ED00";
        invocation =
          "${getExe enrollment_program} /lists/db.esl /lists/KEK.esl"
          + " /lists/PK.auth /lists/loader.efi /lists/db.pem";
        markFile = "/persist/restart";
        reasonFile = "/run/key-enrollment/reason";
        restart = "echo guest: restart; reboot -f";
      };
  guest_program = writeShellScript "guest-program" ''
    export PATH=${
      makeBinPath [
        coreutils
        kmod
        busybox
        efibootmgr
      ]
    }
    mkdir -p /proc /sys /dev /run /tmp /etc
    mount -t proc proc /proc
    mount -t sysfs sys /sys
    mount -t devtmpfs dev /dev
    mount -t tmpfs run /run
    mount -t tmpfs tmp /tmp
    mount -t securityfs security /sys/kernel/security
    exec > /dev/console 2>&1
    modprobe -d ${variable_modules} efivarfs
    variables=/sys/firmware/efi/efivars
    mount -t efivarfs variables "$variables"
    global_guid=8be4df61-93ca-11d2-aa0d-00e098032b8c
    state_text() {
      for name in SetupMode SecureBoot; do
        echo "guest: $1 $name $(od -An -tu1 -j4 -N1 "$variables/$name-$global_guid" | tr -d ' ')"
      done
    }
    state_text before
    if grep -q factory_provision /proc/cmdline; then
      factory=SecureBootSetup-7b59104a-c00d-4158-87ff-f04d6396a915
      printf '\007\000\000\000\001\001\001\000\000\000\000' > "$variables/$factory"
    fi
    if grep -q fortnite_entry /proc/cmdline; then
      echo "guest: Fortnite started by the firmware"
    fi
    if grep -q restart_case /proc/cmdline; then
      modprobe -d ${variable_modules} -a virtio_pci virtio_blk
      while [ ! -b /dev/vda1 ]; do
        sleep 0.1
      done
      if grep -q restart_mark /proc/cmdline; then
        mkdir -p /persist
        touch /persist/restart
      fi
      if ! grep -q -e entry_absence -e fortnite_entry /proc/cmdline; then
        efibootmgr --quiet --create-only --bootnum ED00 --disk /dev/vda --part 1 --label Fortnite \
          --loader '\EFI\fortnite\kernel.efi' --unicode \
          'initrd=\EFI\fortnite\initrd.img console=ttyS0 panic=-1 restart_case fortnite_entry'
      fi
      if grep -q late_setup_mode /proc/cmdline; then
        printf '\006\000\000\000\001' > /run/late_setup_mode
        mount --bind /run/late_setup_mode "$variables/SetupMode-$global_guid"
      fi
      status=0
      ${getExe restart_program} || status=$?
      state_text after
      if [ -f /run/key-enrollment/reason ]; then
        echo "guest: reason $(cat /run/key-enrollment/reason)"
      fi
      echo "guest: end $status"
      poweroff -f
    fi
    if grep -q late_setup_mode /proc/cmdline; then
      printf '\006\000\000\000\001' > /run/late_setup_mode
      mount --bind /run/late_setup_mode "$variables/SetupMode-$global_guid"
    fi
    status=0
    ${getExe enrollment_program} /lists/db.esl /lists/KEK.esl /lists/PK.* \
      /lists/loader.efi /lists/db.pem || status=$?
    state_text after
    echo "guest: end $status"
    poweroff -f
  '';
  guest_initrd = makeInitrd {
    contents = [
      {
        object = guest_program;
        symlink = "/init";
      }
    ];
  };
  firmware =
    (OVMF.override {
      secureBoot = true;
      tpmSupport = true;
    }).overrideAttrs
      (attributes: {
        postPatch = (attributes.postPatch or "") + ''
          substituteInPlace OvmfPkg/OvmfPkgX64.dsc \
            --replace-fail 'PcdRequireSelfSignedPk|FALSE' 'PcdRequireSelfSignedPk|TRUE'
        '';
      });
in
stdenv.mkDerivation {
  name = "key_enrollment";
  src = ./.;
  requiredSystemFeatures = [ "kvm" ];
  nativeBuildInputs = [
    cpio
    dosfstools
    efitools
    gptfdisk
    mtools
    openssl
    python3
    qemu_kvm
    sbsigntool
    swtpm
  ];
  env = {
    FIRMWARE = "${firmware.fd}/FV";
    GUEST_INITRD = "${guest_initrd}/initrd";
    IMAGE_PROGRAM = getExe core_image.listed_image;
    KERNEL = "${linux_latest}/bzImage";
  };
  buildPhase = ''
    runHook preBuild
    python3 key_enrollment.py
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
