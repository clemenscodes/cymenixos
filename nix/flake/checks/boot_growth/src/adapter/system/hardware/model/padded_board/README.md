# Padded board

The adapter `padded_board` of the port `system.hardware.model`: the model of the targets of the
gate of the boot volume, whose setting `padding` names a file that the adapter adds to the contents
of the initramfs of every flavor, so every generation of the gate has an initramfs as large as that
file and of its own.
