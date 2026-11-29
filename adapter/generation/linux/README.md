# Linux

The adapter `linux` of the port `generation`. Its activation is a plan: it mounts `/run`, links
every configuration file to its source, follows every contributed step after the steps `runtime`
and `configuration` it names, and hands off to the first process of the service manager. The
generation is a directory with the activation, the image of the kernel and the image of the
initramfs, and its boot entry states the parameters of the kernel.
