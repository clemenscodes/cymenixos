# Start list

Starts virtual machines with the firmware OVMF and an image of GRUB with a signed list, as the core image of GRUB
builds it. A current and an older kernel without a signature start with Secure Boot on, and with it off. A changed kernel or initrd,
an unlisted kernel and unlisted parameters are refused. A changed menu on the disk has no effect, the editor and the
console are closed, and the same menu gives the same image.
