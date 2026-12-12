# Error

The errors of the general domain, each a value whose `variant` names its kind, beside those of
the module system, whose constructors it offers as well, so a concept reaches every error through
one namespace. Every constructor comes from `error_value` of the module system.

- `absence` of an authority, an action, an acknowledgement, the enforcement of a condition by a
  mechanism, a mechanism that realizes an action, a factor that a service requires beside the
  password, a grant that the role of an account needs, a `variant_field` that the variant of a
  structure requires, an `alternative`, one of several fields of which a structure states exactly
  one, a `volume` the root names on a partition with a subpool, a `concern` whose exception a
  role states while the flavor has no node of it, a `service` that the port a service depends on
  does not contribute, the `file_system` of the root partition, a `disk` of the pool of the root,
  the `boot_code` partition of the kind in which the bootloader installs its code, such as
  `bios_boot` or `efi_system`, the `installation` of the bootloader for a medium, and the
  `identifier` by which the initramfs finds the medium of the pool of the root;
- `excess` of a `variant_field` the variant of a structure does not take, an `alternative`, where a
  structure states more than one, a `mount_point` the root states itself, and a `volume` the root
  names on a partition without a subpool;
- `mismatch` of an authority, an `account`, where a configuration of an account states an entry
  of `preferences` beside its own, an ownership, where a grantor grants a resource of another owner, a
  `member_count`, where a combination states a count of members its variant does not take, a
  `threshold` outside the count of its policies, and a `mapper_name`, where the name of a pool, a
  partition, a volume or a role of a disk contains a dash, which joins the names of the device
  mapper;
- `collision` of the `root`, the mount point `/` on a file system that is not the root, and of
  the `notification_service`, a center of the notifications beside a panel that serves the
  notifications of the same user itself.

`description` turns an error of either into the text a person reads, through `descriptions`.
