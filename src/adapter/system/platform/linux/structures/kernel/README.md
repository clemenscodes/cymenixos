# Kernel

The kernels of Linux. `modules` states the modules of a kernel of Linux that every adapter of the
port `flavors.(flavor).startup.kernel` for Linux takes as its setting `modules`, so no port knows a
module: those it loads at the start, `start`, none by default, the text of their options,
`configuration`, empty by default, and those it refuses, `refusals`, `snd_pcsp` by default. A switch
between two adapters of Linux retains them, since both state the same structure.
