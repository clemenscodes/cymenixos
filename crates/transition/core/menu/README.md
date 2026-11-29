# transition_core_menu

The domain of the menu of a bootloader: its header, the template of an entry with the
placeholders `@title@`, `@kernel@`, `@initramfs@` and `@parameters@`, and the boot entries of the
generations, newest first. The menu is text, and the template is data of the bootloader, so this
crate knows no bootloader.
