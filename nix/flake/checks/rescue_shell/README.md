# Rescue shell

Boots the kernel and the initramfs of the machine of the gate `boot` directly, beside a disk whose
root partition begins with 1 MiB of zeros,
so the initramfs cannot mount the root and hands its process to the rescue shell of the platform.
The gate types `exit` once the plan reports the failed step, and a command of busybox once the
rescue reports that the shell ended. It fails unless the console shows the output of that command,
which only a new shell prints, since a rescue whose shell ends would make the kernel panic.
