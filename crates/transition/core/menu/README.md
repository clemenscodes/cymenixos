# transition_core_menu

The domain of the menu of a bootloader: its header, the template of an entry with the
placeholders `@title@`, `@identifier@`, `@kernel@`, `@initramfs@` and `@parameters@`, and the boot
entries of the generations, each with its flavor and its ordinal, the number of its generation. The
menu is text, and every template is data of the bootloader, so this crate knows no bootloader.

Where the bootloader states a template of a group, with `@title@`, `@identifier@` and `@entries@`,
and a template of the selection, with `@default@`, the menu nests: after its header and the
selection, whose default is the entry `default`, comes the newest generation of the default flavor
as the entry `default`, then the group `flavors` with the title `Flavors`, which contains a group for
every flavor, the default flavor first, and in it every generation of that flavor, newest first,
each with the identifier `<flavor>-<ordinal>`. `entry_path` names such an entry for the start
after the next, `flavors>eac>eac-16`. Without those templates the menu lists every entry after its
header, as a bootloader that knows no groups demands.
