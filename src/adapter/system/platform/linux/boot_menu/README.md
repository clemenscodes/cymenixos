# Boot menu

The menu of the generations of a machine of the platform Linux and the one location of what every
menu and every start of a flavor shares. The platform hands it to the declarations as
`platform.boot_menu`.

- `location` takes the mount point of the boot files and a path of the system, and yields the path
  of the bootloader below that mount point, always with a leading slash, whether the mount point
  ends with a slash or not. It strips the mount point only where it is a whole directory of the
  path, so `/bootstrap` stays whole below `/boot`. The menu of GRUB and the writers of the disks
  name every boot file through it the same way.
- `flavor_order` takes the `flavor_names` and the `default_flavor`, and yields the default flavor
  first and every other flavor after it.
- `activation_parameter` takes the path of a generation and a flavor, and yields the kernel
  parameter `init` that starts the activation of that flavor of that generation.
- `menu` takes what the bootloader offers in the channel `bootloader`, the interface of the kernel of every flavor by
  its name, and the default flavor, and yields the menu of the first generation, which every writer
  of the disks locations beside the boot files: its `flavor_order`, and its `text`, the header of the
  menu and an entry for every flavor in that order, filled from the template of an entry with the
  title, the kernel and the initramfs of the flavor below the boot directory and the name of the
  generation, and the parameters of its kernel with its activation parameter. The text retains
  two placeholders, `@generation_name@` and `@generation@`, which the writer fills with the name
  and the path of the generation it receives.
