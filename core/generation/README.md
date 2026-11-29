# Generation

A generation is what a machine boots and a transition activates. The port `generation` depends on
the kernel, the initramfs and the service manager, receives the work of the activation, its
`configuration_files` and its `steps`, and offers its path, the image of its kernel, the image of
its initramfs and the parameters of the kernel its boot entry states. The extension adds
`generation`, an option, which a platform fills with its own adapter.
