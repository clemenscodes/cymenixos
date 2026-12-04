# Flash machine

The part `flash_machine` of the gates of the flash: the machine of the gates on the board
`sata_board` of `src/adapter`, with the flash of the adapter `coreboot`, the key of SSH of the owner for its rescue, the public key of the card of
`foreign_code` and the hash of a password of the superuser, and the image of its flash, which the
writer makes from the image of the part `coreboot_image` with the secret key of that card and a
host key of dropbear the build creates. The gates `flash_rescue` and `flash_signed_boot` share it.
