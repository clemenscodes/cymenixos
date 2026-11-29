# Generation

A generation is what a machine boots and a transition activates. The port `generation` depends on
the kernel, the initramfs, the service manager and the bootloader, if there is one, receives the
work of the activation, its `configuration_files`, its `steps`, which run once while the machine
starts, and its `transition_steps`, which run on every activation, the start and every switch, and
offers its path, the image of its kernel, the image of
its initramfs and the parameters of the kernel its boot entry states. The extension adds
`generation`, an option, which a platform fills with its own adapter.
