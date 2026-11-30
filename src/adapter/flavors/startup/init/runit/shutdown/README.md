# The shutdown of runit

The plan of stage 3 of runit, which runs once stage 2 has ended and runsvdir has stopped every
service. It turns off every swap and syncs the disks, then unmounts every file system it can,
remounts the others read only and remounts the root read only, so the machine halts or reboots
with clean file systems even where an unmount fails.
