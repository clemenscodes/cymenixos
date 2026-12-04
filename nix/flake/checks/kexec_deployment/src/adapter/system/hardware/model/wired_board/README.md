# Wired board

The adapter `wired_board` of the port `system.hardware.model`: the model of the target of the gate
of the deployment over SSH, a board with a network card of the kind e1000, whose module it
contributes to `modules.demand` of the initramfs of every flavor, so the initramfs of the target
reaches the network before it unlocks.
