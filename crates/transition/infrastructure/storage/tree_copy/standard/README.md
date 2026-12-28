# transition_infrastructure_storage_tree_copy_standard

The adapter of the port `tree_copy` that copies trees and secrets with the standard library
alone. A tree, such as the boot files of a generation in the store, is copied into its target
directory by directory: every directory is created with the mode 0755, and every file is written
anew with the mode 0644, or 0755 where its source is executable by its owner, so the read-only
modes of the store never reach the target and a file that already exists is replaced, unless both
are programs of EFI that differ by their signature alone: the same bytes once the checksum, the
entry of the certificate table and the certificate table with the padding before it are left out.
Such a target, such as GRUB on an EFI system partition that the card of the owner signed, stays,
so a renewal of the boot code retains its signature. The modes
are set when a file is created and never changed afterwards, since a file system such as vfat
refuses such a change. A secret, such as a key file, is copied with the mode 0400 below parent
directories the adapter creates with the mode 0700. A copy, such as the repository of a flake,
retains every directory, file and link of its source with its mode, and a link stays a link; its
ownership is either the owner and the group of the source, or the identifier of an account as
owner and as group, which every entry of the copy receives, together with the home of that account:
every directory that the copy creates on its way to its target and that is within that home,
the home itself among them with the mode 0700, belongs to the account as well, so a copy into a
home on a fresh disk never leaves a directory of that home to root.
