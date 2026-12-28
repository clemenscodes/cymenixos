# Early program

The part `early_program` of the platform Linux: a program of an image that starts without the
store, such as the initramfs of `linux_unlocker` in the flash of a machine. It takes the `name` of
the program and the `source`, a program linked statically, and yields the path of a copy without
its symbols at `bin/<name>`, so the image retains its room. Every adapter that hands such an image a
program of its tool, the unlocking, a factor or a subpool, builds it through this part, and the
image writes it at `/bin/<name>`.
