# Firmware variable

`global_guid` is the vendor of the variables the specification of UEFI defines, such as `BootCurrent`, `BootNext`, `PK`
and `SetupMode`. A variable is a file `<name>-<vendor>` of efivarfs, so a wrong vendor reads as an absent variable and
no program notices it. Every program of this repository that names such a variable takes the vendor from here. The check
`key_enrollment` and the cases of `tpm2_tss` state the value on their own, so a wrong one fails there.
