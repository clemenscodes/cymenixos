# Disks

The port `system.hardware.disks.(disk)`: every disk of the machine, an entry named by its role,
such as `system` or `first`, with its `serial`, the serial the disk reports, and its `namespace`,
the namespace of an NVMe controller where the controller divides its disk into several, or none.
A disk is named by its role and its serial and never by the path of a device, since the kernel
names devices in the order it finds them. A pool names its disks by their roles. A disk is an
entry without an adapter, since it is a fact of the hardware, and a change of its serial or its
namespace needs an installation.
