# Layer handoff

The move of a layer of an overlay that the initramfs mounted, such as the share of the store below
its layer in memory or the image of a root of squashfs, out of the root of the initramfs into the
root of the system before `switch_root`. `layer_handoff` takes the directory of the layer in the
initramfs, such as `/layers/shares/store/share`, and yields the invocation that mounts a file system
in memory at `/run` of the new root where none is mounted yet and moves the mount of the layer to
the same path below it, such as `/run/layers/shares/store/share`. The overlay retains its layers,
which it retains by their mounts and never by their paths, and `switch_root` finds nothing mounted
left in the old root, which it empties. The activation mounts its own `/run` above that location, so
the layers stay out of sight.
