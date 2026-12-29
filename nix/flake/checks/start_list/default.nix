{
  OVMF,
  busybox,
  dosfstools,
  gptfdisk,
  grub2_efi,
  lib,
  linux_6_18,
  linux_latest,
  makeInitrd,
  mtools,
  openssl,
  python3,
  python3Packages,
  qemu_kvm,
  repository_path,
  callPackage,
  sbsigntool,
  stdenv,
  writeShellScript,
}:
let
  inherit (lib) getExe makeBinPath;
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
        platform_modules = [
          "serial"
          "terminal"
        ];
      };
  guest_program = writeShellScript "guest-program" ''
    export PATH=${makeBinPath [ busybox ]}
    mkdir -p /proc /sys /dev
    mount -t proc proc /proc
    mount -t sysfs sys /sys
    mount -t devtmpfs dev /dev
    exec > /dev/console 2>&1
    dmesg | grep -i 'secure boot' | sed 's/^/guest: /'
    echo "guest: started $(uname -r) with $(cat /proc/cmdline)"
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
  firmware = (OVMF.override { secureBoot = true; }).fd;
in
stdenv.mkDerivation {
  name = "start_list";
  src = ./.;
  requiredSystemFeatures = [ "kvm" ];
  nativeBuildInputs = [
    dosfstools
    gptfdisk
    mtools
    openssl
    python3
    python3Packages.virt-firmware
    qemu_kvm
    sbsigntool
  ];
  env = {
    FIRMWARE = "${firmware}/FV";
    GUEST_INITRD = "${guest_initrd}/initrd";
    IMAGE_PROGRAM = getExe core_image.listed_image;
    NEW_KERNEL = "${linux_latest}/bzImage";
    OLD_KERNEL = "${linux_6_18}/bzImage";
  };
  buildPhase = ''
    runHook preBuild
    python3 start_list.py
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}
