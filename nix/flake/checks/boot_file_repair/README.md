# Boot file repair

Runs two programs of the start on files instead of disks. `boot-environment` must write an absent
or a truncated block, overwrite the bytes of one that names an entry, leave an empty one untouched and
write nothing where the machine has no boot files. `vfat-repair` must repair a FAT that a loss of
power damaged, whose file `grubenv` names a free cluster, leave a sound one untouched and fail
where the device is absent.
