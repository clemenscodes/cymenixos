# Startup

The start of a machine. The port `startup.kernel` receives parameters of its command line and
offers its image, its modules, its version and its parameters. The port `startup.initramfs`
depends on the kernel, receives the early work of other ports, the modules to load and the steps
to follow before the root is mounted, and offers its image. The port `startup.bootloader` offers
the path of its menu, the header of the menu and the template of an entry, whose placeholders
`@title@`, `@kernel@`, `@initramfs@` and `@parameters@` a transition fills for every generation.
The extension adds `startup`, an option, since a machine that a host starts has none.
