# Processor

The port `system.hardware.processor`: the processor of a machine. Its adapter contributes what
the processor needs in every flavor, such as the update of its microcode and the module of the
kernel for its virtualization. A machine that states `system.hardware` states its processor, and
a node without an adapter is a processor that needs nothing.
