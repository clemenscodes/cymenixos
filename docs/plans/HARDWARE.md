# The first installation on real hardware

This note is a plan under `docs/plans`, so it decides nothing. It is the path from the gates to the
first installation of a machine on real hardware through `cymenixos install`, for any machine,
step by step, with every step that writes onto a disk at the end. CymenixOS knows no machine: the
flake of the machine states it, and every value in angle brackets comes from the inventory of
stage 1.

## What the gates prove

`machine_run.installation` is the function the flake of the machine calls. It returns the stick of
the machine, the image of that stick, and its rehearsal in QEMU, for every firmware CymenixOS
has. Three gates call it exactly as the flake of a machine does, each with a flavor of real
hardware, and build the image of the stick beside the rehearsal:

| Gate | Firmware | Board, disk and stick |
|---|---|---|
| `usb_installation`, `usb_installation_image` | `uefi` through OVMF | `pc`, NVMe, USB behind xHCI |
| `bios_installation`, `bios_installation_image` | `bios` through the BIOS of QEMU | `pc`, AHCI, USB behind xHCI |
| `libreboot_installation`, `libreboot_installation_image` | `libreboot` through a GRUB payload that only reads `grub.cfg` | `q35` with ICH9, AHCI, USB behind xHCI |

In each, the stick boots from USB and logs root in, `/run/installation/modules` finds every driver
of the disk and of the keyboard in the initramfs of the target, `/run/installation/install
--overwrite <serial>` installs, `/run/installation/plan` reports every layer as present, and the
target boots alone to its login prompt. Without a module of the keyboard in the model, `modules`
names it and nothing is written. `nvme_installation` proves native 4K sectors and LUKS, LVM and
btrfs on NVMe, and that a second disk the machine declares retains every byte. `storage_overwrite`
proves that a disk with data is never overwritten without `--overwrite` and its serial.

What no gate can prove is the board itself: its firmware, its devices and its keyboard. The stick
checks them on the real machine, in stage 4, before anything is written.

## Stage 1: the inventory, only reading, on the system the machine runs now

```
lsblk --output NAME,MODEL,SERIAL,LOG-SEC,PHY-SEC,SIZE,TYPE,MOUNTPOINTS
ls -l /dev/disk/by-id
ls /sys/firmware/efi
lspci -k
```

- [ ] `<firmware>`: `uefi` where `/sys/firmware/efi` exists, `libreboot` where the flash has
  Libreboot with its GRUB, and `bios` otherwise.
- [ ] `<target serial>`: the serial of the disk CymenixOS will own, a disk without data that
  matters, never the disk the current system runs from. Its link in `/dev/disk/by-id` must end in
  `_<target serial>` or `-<target serial>`, or in `_<target serial>-0:0` for a disk on USB.
- [ ] `<controller>` and `<sector size>`: `nvme` for a disk whose name starts with `nvme`, `ahci`
  for a disk on SATA, and `LOG-SEC` of the disk, 512 or 4096.
- [ ] `<processor>`: `amd` or `intel`.
- [ ] `<board>`: `q35` for a machine with the chipset ICH9, such as most machines of Libreboot,
  and `pc` otherwise. It shapes only the rehearsal.
- [ ] `<modules>`: from `lspci -k`, the driver in use of the controller of the disk (`nvme`,
  `ahci`, `vmd`), of USB (`xhci_pci`, `ehci_pci`, `uhci_hcd`) and of the keyboard (`usbhid` and
  `hid_generic` for a keyboard on USB, `i8042` and `atkbd` for the keyboard of a laptop), and
  `sd_mod`, `usb_storage` and `uas` for the stick. The kernel of CymenixOS builds them all as
  modules, and the initramfs contains only the modules the adapter of the model names. Stage 4
  checks the list on the machine itself.
- [ ] `<stick serial>`: the serial of the stick, from `ls -l /dev/disk/by-id/usb-*` with the stick
  plugged in, whose link is `usb-<vendor>_<model>_<stick serial>-0:0`.

## Stage 2: the flake of the machine

The flake of the machine consumes CymenixOS as the gate `consumer` shows.

### The adapter of the model

`src/adapter/system/hardware/model/<machine>/default.nix`, beside a `README.md` that says what the
model is, in the form of `usb_board`, `bios_board` and `libreboot_board` of the gates:

```nix
{ cymenixos, ... }:
let
  inherit (cymenixos) adapter contribution ports;
in
adapter {
  port = ports.system.hardware.model;
  name = "<machine>";
  receivers = [ ports.flavors.startup.initramfs ];
  implementation = _: {
    contributions = [
      (contribution ports.flavors.startup.initramfs {
        modules.demand = [ <modules> ];
      })
    ];
  };
}
```

### The flavor, the system and the installation

`flake.nix` of the machine, in the form of the three gates. The flavor is one of real hardware: it
has no `virtualization.hardware`, whose adapter `qemu` would put the console on the serial port,
so the kernel writes to the screen and the login runs on `tty1`, and it states `linux_pam`,
without which `login` aborts. The pool gains the boot partitions of its firmware through
`firmware.adapter`, which a pool of `libreboot` leaves out, since its GRUB lives in the flash.

```nix
{
  inputs.cymenixos.url = "<url of CymenixOS>";
  outputs =
    { cymenixos, ... }:
    let
      architecture = "x86_64-linux";
      machine_run = cymenixos.machine_run.${architecture};
      platform = cymenixos.lib.${architecture}.extension [ ./src/adapter ];
      bootloaders = {
        uefi = "grub_efi";
        bios = "grub_bios";
        libreboot = "grub_libreboot";
      };
      pool_firmwares = {
        uefi.firmware.adapter = "uefi";
        bios.firmware.adapter = "bios";
        libreboot = { };
      };
      flavor = {
        startup = {
          kernel = {
            adapter = "linux";
            parameters = [ "quiet" ];
          };
          initramfs.adapter = "cpio";
          init.adapter = "runit";
        };
        base = {
          hierarchy.adapter = "linux";
          userland.adapter = "gnu";
          logging.adapter = "svlogd";
        };
        hardware.devices.adapter = "eudev";
        session.login = {
          adapter = "agetty";
          terminals = [ "tty1" ];
        };
        security.authentication.stack.adapter = "linux_pam";
        identity.host_name = {
          adapter = "linux";
          name = "<machine>";
        };
      };
      system = {
        users.adapter = "account_database";
        hardware = {
          disks.target.serial = "<target serial>";
          firmware.platform.adapter = "<firmware>";
          processor.adapter = "<processor>";
          model.adapter = "<machine>";
        };
        startup.bootloader = {
          adapter = bootloaders."<firmware>";
          menu.timeout = 3;
        };
        storage = {
          adapter = "linux";
          root = {
            pool = "system";
            partition = "root";
          };
          pools.system = {
            adapter = "gpt";
            disks = [ "target" ];
            partitions.root = {
              position = 1;
              filesystem.adapter = "ext4";
            };
          }
          // pool_firmwares."<firmware>";
          disks.adapter = "device";
        };
      };
      installation = machine_run.installation {
        name = "rehearsal";
        inherit platform system flavor;
        stick_serial = "<stick serial>";
        controller = "<controller>";
        sector_size = <sector size>;
        board = "<board>";
      };
    in
    {
      packages.${architecture}.stick = installation.image;
      checks.${architecture}.rehearsal = installation.rehearsal;
    };
}
```

The first installation retains this layout, an ext4 root and the boot partitions of the firmware,
exactly what the gates prove. The encrypted layout of `nvme_installation` comes after the first
boot.

## Stage 3: the rehearsal in QEMU

- [ ] `nix build .#checks.x86_64-linux.rehearsal` ends with 0.

The rehearsal boots the stick of the machine from a USB stick in QEMU, types the commands of stage
5 at its prompt onto a blank disk with `<target serial>`, `<controller>` and `<sector size>`, and
boots the target alone the way its firmware boots. It proves the flake of the machine, its serial
and the modules QEMU has a device for: `nvme`, `ahci`, `sd_mod`, `xhci_pci`, `usb_storage`,
`i8042` and `atkbd`.

## Stage 4: the stick on the machine, nothing written

- [ ] `nix build .#stick`, then write it onto the stick by its link, never by `/dev/sdX`:
  `dd if=result/disk.raw of=/dev/disk/by-id/usb-<stick link> bs=4M conv=fsync status=progress`.
  Every byte of the stick is lost, so check the link twice. The image is about 3 GB.
- [ ] The firmware:
  - `uefi`: in its setup, Secure Boot off and CSM off; boot the entry `UEFI: <stick>` from its
    boot menu;
  - `bios`: boot the stick from the boot menu of the BIOS;
  - `libreboot`: in the menu of its GRUB, the entry that searches for `grub.cfg` on USB.
- [ ] The screen shows the start, and root is logged in on `tty1`. A black screen means the stick
  misses a module of the graphics: back to stage 2.
- [ ] `/run/installation/modules` ends with `cymenixos installation: every driver is in the
  initramfs`. It follows the real disk of `<target serial>` and the real keyboard through `/sys`
  and names every module the initramfs of the target lacks. Each one it names goes into
  `<modules>`, then back to stage 2. This proves that the target finds its disk and takes the keys
  of its keyboard on this machine.
- [ ] `/run/installation/plan` ends with 4 and lists every layer as missing on a blank disk, or
  ends with 5 and names the disk as contradicting where it has data on it. It never writes.

## Stage 5: the installation

- [ ] A backup of everything that matters, restored once as a test. Only a backup that was
  restored counts.
- [ ] Unplug every disk of the machine but the stick and the disk of `<target serial>`. The gates
  show that a declared neighbour retains every byte, but a disk that is not attached cannot be lost.
- [ ] `/run/installation/install --overwrite <target serial>`.
- [ ] `/run/installation/plan` ends with 0 and reports every layer as present.
- [ ] `uefi` only: `/run/installation/boot_entry` writes the entry `cymenixos` into the variables
  of the firmware and lists the entries, so a firmware that boots no fallback path boots the disk.
- [ ] Remove the stick and reboot. GRUB shows `cymenixos 1 console`, and `tty1` shows
  `<machine> login:`. On `libreboot`, the first entry of the GRUB of the flash finds the
  `grub.cfg` of the disk.

The stick stays as the machine of rescue: it boots without the disk, and `/run/installation/plan`
reports every layer.

## Stage 6: after the first boot

- [ ] Plug the other disks back in and boot again. The disk is found by the identifiers of its
  partitions, so another disk changes nothing.
- [ ] Every finding of stages 4 and 5 becomes a gate before it is fixed, as far as QEMU can show
  it.
- [ ] Then the encrypted layout of `nvme_installation`, with a passphrase as the recovery of the
  key file; stage 4 has proven the modules of the keyboard in the initramfs.

## Proposals for the owner

These are open and decide nothing until the owner decides them in `docs/ROADMAP.md`:

1. `cymenixos install` writes the boot entry itself on `uefi`, as `/run/installation/boot_entry`
   does now on the stick.
2. The flavor of real hardware above becomes a flavor CymenixOS ships, since every machine
   repeats it.
