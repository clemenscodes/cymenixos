# Model

The port `system.hardware.model`, an `Option`: the model of a machine, such as a laptop of a
certain make, whose adapters contribute what its devices need in every flavor, such as the modules
of the kernel its storage needs early or the quirks of its keyboard. Its node selects a list of
adapters, side by side, such as the board beside a card in a slot of the board. CymenixOS ships no
adapter for it: a machine brings the adapters of its own model beneath this port in its own tree.
