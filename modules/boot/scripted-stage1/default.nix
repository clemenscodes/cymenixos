{...}: {
  disabledModules = [
    "system/activation/top-level.nix"
    "system/boot/stage-1.nix"
    "system/boot/luksroot.nix"
    "system/boot/clevis.nix"
    "system/boot/clevis-luks-askpass.nix"
    "system/boot/initrd-network.nix"
    "system/boot/initrd-ssh.nix"
    "system/boot/initrd-openvpn.nix"
    "system/boot/stratisroot.nix"
    "system/boot/systemd/initrd.nix"
    "system/boot/systemd/initrd-secrets.nix"
  ];

  imports = [
    ./system/activation/top-level.nix
    ./system/boot/stage-1.nix
    ./system/boot/luksroot.nix
    ./system/boot/clevis.nix
    ./system/boot/clevis-luks-askpass.nix
    ./system/boot/initrd-network.nix
    ./system/boot/initrd-ssh.nix
    ./system/boot/initrd-openvpn.nix
    ./system/boot/stratisroot.nix
    ./system/boot/systemd/initrd.nix
    ./system/boot/systemd/initrd-secrets.nix
    ./config/console.nix
    ./tasks/filesystems/btrfs.nix
    ./tasks/filesystems/ext.nix
    ./tasks/filesystems/vfat.nix
    ./tasks/lvm.nix
  ];
}
