{
  bc,
  bison,
  elfutils,
  flex,
  lib,
  linux_6_12,
  openssl,
  perl,
  stdenv,
  xz,
}:
let
  options = [
    "64BIT"
    "AIO"
    "ACPI"
    "ATA"
    "BINFMT_ELF"
    "BINFMT_SCRIPT"
    "BLK_DEV"
    "BLK_DEV_DM"
    "BLK_DEV_INITRD"
    "BLK_DEV_NVME"
    "BLK_DEV_SD"
    "BLOCK"
    "CRYPTO_AES"
    "CRYPTO_CBC"
    "CRYPTO_ECB"
    "CRYPTO_HMAC"
    "CRYPTO_SHA256"
    "CRYPTO_SHA512"
    "CRYPTO_USER_API_HASH"
    "CRYPTO_USER_API_SKCIPHER"
    "CRYPTO_XTS"
    "DEVTMPFS"
    "DMI"
    "DMIID"
    "DEVTMPFS_MOUNT"
    "DM_CRYPT"
    "EPOLL"
    "EVENTFD"
    "EXT4_FS"
    "FILE_LOCKING"
    "FB"
    "FB_SIMPLE"
    "FRAMEBUFFER_CONSOLE"
    "FUTEX"
    "HID"
    "HID_GENERIC"
    "HIDRAW"
    "INPUT"
    "INPUT_KEYBOARD"
    "KEXEC"
    "KERNEL_XZ"
    "KEYBOARD_ATKBD"
    "MD"
    "MTD"
    "MTD_SPI_NOR"
    "MULTIUSER"
    "NET"
    "NVME_CORE"
    "PCI"
    "POSIX_TIMERS"
    "PRINTK"
    "PROC_FS"
    "RD_XZ"
    "SATA_AHCI"
    "SERIAL_8250"
    "SERIAL_8250_CONSOLE"
    "SERIO"
    "SERIO_I8042"
    "SHMEM"
    "SIGNALFD"
    "SPI"
    "SPI_INTEL_PCI"
    "SPI_MEM"
    "SYSFB_SIMPLEFB"
    "SYSFS"
    "TIMERFD"
    "TMPFS"
    "TTY"
    "UNIX"
    "UNIX98_PTYS"
    "USB"
    "USB_EHCI_HCD"
    "USB_HID"
    "USB_SUPPORT"
    "USB_XHCI_HCD"
    "VGA_CONSOLE"
    "VT"
    "VT_CONSOLE"
    "X86_TSC"
  ];
  option_flags = lib.concatMapStringsSep " " (
    option: "--enable ${option}"
  ) options;
in
stdenv.mkDerivation {
  pname = "unlocker-kernel";
  inherit (linux_6_12) version src;
  nativeBuildInputs = [
    bc
    bison
    elfutils
    flex
    openssl
    perl
    xz
  ];
  dontConfigure = true;
  postPatch = "patchShebangs scripts";
  buildPhase = ''
    make tinyconfig
    scripts/config ${option_flags}
    make olddefconfig
    for option in ${toString options}; do
      if ! grep --quiet "^CONFIG_$option=y" .config; then
        echo "error: unlocker-kernel: CONFIG_$option is not built in" >&2
        exit 1
      fi
    done
    if grep --quiet '^CONFIG_INET=y\|^CONFIG_NETDEVICES=y\|^CONFIG_MODULES=y' .config; then
      echo "error: unlocker-kernel: a network stack or modules are built in" >&2
      exit 1
    fi
    make -j"$NIX_BUILD_CORES" bzImage
  '';
  installPhase = ''
    mkdir "$out"
    cp arch/x86/boot/bzImage "$out/kernel"
  '';
}
