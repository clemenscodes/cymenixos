# transition_core_menu

The domain of the menu of a bootloader: its header, the template of an entry with the
placeholders `@title@`, `@identifier@`, `@kernel@`, `@initramfs@` and `@parameters@`, and the boot
entries of the generations, each with its flavor and its ordinal, the number of its generation. The
menu is text, and every template is data of the bootloader, so this crate knows no bootloader.

Where the bootloader states a template of a group, with `@title@`, `@identifier@` and `@entries@`,
and a template of the selection, with `@default@`, the menu nests: after its header and the
selection, whose default is the entry `default`, comes the newest generation of the default flavor
as the entry `default`, then the newest generation of every other flavor as an entry with the name
of its flavor as its identifier, such as `eac`, so every flavor starts from the top, then the group `flavors` with the title `Flavors`, which contains a group for
every flavor, the default flavor first, and in it every generation of that flavor, newest first,
each with the identifier `<flavor>-<ordinal>`. `entry_path` names such an entry for the start
after the next, `flavors>eac>eac-16`. Without those templates the menu lists every entry after its
header, as a bootloader that knows no groups demands.

The `Firmware` of a menu, where it has one, maps every flavor the firmware starts itself, such as
`eac`, to a byte, and states the template of its entries. Every entry of such a flavor, also the
entry `default` at the top, takes that template instead of the template of an entry, with the
placeholders `@title@`, `@identifier@` and `@boot_number@`, and also `@kernel@`, `@initramfs@` and
`@parameters@`, so the entry starts the same generation through the bootloader where the firmware
cannot start it. The `BootNumber` of an entry is the number of its entry
`Boot####` of the firmware, four upper case hexadecimal digits: the byte of its flavor, then its
ordinal modulo 256, so generation 5 of a flavor with the byte `C3` is `C305`. The order and the
nesting of the menu stay the same. The `FirmwareList` of a menu has one line for every entry of a
firmware flavor, the flavors in the order of the menu and the generations of every flavor newest
first, each line `<boot number> <flavor> <ordinal> <kernel> <initramfs> <parameters>`, the
parameters separated by spaces, such as
`C305 eac 5 /boot/cymenixos/files/a-bzImage /boot/cymenixos/files/b-initrd quiet init=/nix/store/c/init`.
