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
    "CRYPTO_SHA256"
    "CRYPTO_USER_API_SKCIPHER"
    "CRYPTO_XTS"
    "DEVTMPFS"
    "DEVTMPFS_MOUNT"
    "DM_CRYPT"
    "E1000"
    "E1000E"
    "EPOLL"
    "ETHERNET"
    "EVENTFD"
    "EXT4_FS"
    "FB"
    "FB_SIMPLE"
    "FRAMEBUFFER_CONSOLE"
    "FUTEX"
    "HID"
    "HID_GENERIC"
    "INET"
    "INPUT"
    "INPUT_KEYBOARD"
    "KEXEC"
    "KERNEL_XZ"
    "KEYBOARD_ATKBD"
    "MD"
    "MULTIUSER"
    "NET"
    "NET_VENDOR_INTEL"
    "NETDEVICES"
    "NVME_CORE"
    "PACKET"
    "PCI"
    "PRINTK"
    "PROC_FS"
    "RD_ZSTD"
    "RTC_CLASS"
    "SATA_AHCI"
    "SERIAL_8250"
    "SERIAL_8250_CONSOLE"
    "SERIO"
    "SERIO_I8042"
    "SHMEM"
    "SIGNALFD"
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
    "USB_STORAGE"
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
  pname = "rescue-kernel";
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
    make -j"$NIX_BUILD_CORES" bzImage
  '';
  installPhase = ''
    mkdir "$out"
    cp arch/x86/boot/bzImage "$out/kernel"
  '';
}
