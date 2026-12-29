# Platform update

The signed update of `PK` that a declaration states as `platform_update`, checked by `verification` while the machine is
built, so an update that the firmware would refuse ends the build.

The signature covers the name `PK`, its GUID, the attributes, the time in the header and the list, and nothing of a
machine. So one update, signed once with the card of the platform key, is a public file that serves every machine with
this key and does not expire.
