# Boot signing

The program that signs every file below `/boot` of the root it receives, the menu of GRUB, the
kernels, the initramfs and the archive of the early files among them, with the secret key of
`test_card`, a detached signature `<file>.sig` beside each, as the program `signature` of `cymenixos
boot` signs them with the card on a machine. The GRUB of a flash that checks signatures loads no
file without one. Its keyring lives in a directory of its own for the run alone.
