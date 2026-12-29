# Steps the start can go without

A working note, which decides nothing. The decision it rests on, of 2026-12-29: a machine also
starts when a data disk is missing, with a clear message and without backups to or from it.

Built, not yet judged by the whole gate: the necessity of a step, the steps of the battery, of the
governor and of the drivers, the pools a machine can start without, the cover of their mount
points, the services and tasks that name a path on them, the start from one copy of an encrypted
mirror, and the notification in the session. The check `absent_disk` installs one machine with an
encrypted mirror and two data disks and starts it without each copy, without both data disks,
without the whole mirror, which ends in the rescue shell, and with every disk again.

Open: the notification in a real session; the error for a backup that states no paths, since no
adapter of this repository is a backup, so the evaluation has nothing to recognize one by.

Next to it, reported by the session of oro: no gate starts `memory_stick`, the way back for a
machine that no longer starts. The check `memory_stick` starts the stick through UEFI, through the
GRUB of Libreboot and through a GRUB of a payload. Still open is a gate that installs a target with
foreign disks from the stick. The stick writes nothing to the serial console, so the gate waits for
its name in mDNS. While the system in memory still runs after `installed`, the deployment
recognizes its key and opens no session to the endpoint. QEMU 11.1.2 once aborted in
`usb_packet_copy` with the emulated card during an enrollment; its cause is unknown.

A stick that is still in the machine after the installation can start the machine again, since the
firmware decides the order. The deployment then waits for an endpoint that never comes, while the
system of the stick answers with a new host key, which the deployment does not recognize. The
screen of the system in memory asks to remove the stick. The deployment should also name this case,
and never by a comparison of the text of `ssh`.

## The fault

`invocation_program` runs the rescue shell after every step that fails for good, in the initramfs
and in the start. So a defective battery ends the start, and so does a missing disk that the root
does not need. The README of the system of oro states that the loss of the HDD costs `/mnt/data`
alone; the code does not fulfill that.

## The step

- An invocation states its `necessity`, `root` or `none`, by default `root`, so an adapter that
  states nothing behaves as today.
- A step of the necessity `none` that fails prints the same error, records it in `/dev/step_omissions`, and the
  start goes on. The machine reports every record after the start, as a notification in the session
  and on the console, and its probes fail. Nothing is hidden.
- `cymenixos switch` runs the same phase `transition`. There the error is reported in the same way,
  and the exit code of the switch still shows it.

## The settings of hardware

The thresholds of the battery and the governor of the processor are of the necessity `none` by
nature. That covers a battery that is defective or has no thresholds.
The step that loads the drivers once the root is mounted, those of nvidia among them, is of the
necessity `none` as a whole: the initramfs has loaded every module the root needs, and `modprobe
--all` goes on after a module that does not load.

## The disks

- The necessity follows from the configuration, never from a list by hand: a pool is of the
  necessity `root` if `/`, the store, `/boot`, the persistence, the swap or a path the start reads
  is on it, and every location, volume and import below it inherits that.
- The wait for an absent disk runs once per pool. After it, the unlocking, the import and the mounts
  of that pool are left out and reported as one absence, instead of 15 seconds for each of them.
- A mirror needs one copy. The start waits for all copies up to the bound, then opens those that are
  there, and reports the missing one. The import of ZFS with a missing member, and the same for
  btrfs, which needs `degraded`, are to be tried and not assumed.

## The mount point of an absent pool

The mount point must never be an ordinary directory of the root.

- An empty file system of memory, read only, whose source is named after the absent pool, covers the
  mount point. A write fails with an error, for root as well.
- That is not enough. A backup that only asks whether something is mounted finds a mount, and one
  that reads from there sees an empty directory: with deletion switched on it would empty the copy.
  So a service or a task whose settings name a path below the mount point must not start, and
  reports why. A program that a person starts by hand sees an empty directory; that remains.
- `mount_ownership` runs `chown` on the mount point in the phase `transition`. On the cover it fails,
  so it belongs to the absence of the pool and is left out with it.
- If the disk returns while the machine runs, nothing mounts it by itself. The next start does.

## The proof

Unit cases first: the necessity of every pool of a configuration, and the text of a step that fails
with and without it. Then machines in QEMU, each installed once and started with a disk taken away:

| Machine | Disk taken away | Expectation |
|---|---|---|
| root and data on a disk each | data | the login prompt within its bound, the report, a write to the mount point that fails, a task below it that did not start |
| root and data on a disk each | root | the rescue shell, as today |
| root on a mirror, encrypted | each of the two, in turn | the login prompt, the report of the missing copy |
| root and data on a disk each | none | no report, the data mounted and writable |

Data written before the disk was taken away must still be there once it is back, and nothing may
have been written to the root in its stead.

## The paths of a task

A service or a task states the paths it needs, where its settings do not show them. A backup without
that statement is an error of the evaluation, wherever the evaluation can recognize a backup.
