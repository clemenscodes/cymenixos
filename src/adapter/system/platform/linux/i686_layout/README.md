# i686 layout

The part of the platform Linux that lays out drivers of 32 bits at the paths of the FHS, so a program
of 32 bits finds them as on Arch: a function of a list of drivers of i686, such as the mesa of i686
or the libraries of 32 bits of NVIDIA, that yields one package for the programs of the root
of a flavor. Its `lib32` contains a link to every library of every driver, which the root places at
`/usr/lib32`, where libva of i686 finds `dri` and `GBM_BACKENDS_PATH` names `gbm`. Every vendor file
of EGL, of its external platforms and of Vulkan is below `share` at the directory the driver
states, renamed with `.i686` before `.json` unless its name already names `i686`, as mesa names
its own, such as `/usr/share/vulkan/icd.d/nvidia_icd.i686.json`,
so it never collides with the vendor file of 64 bits of the same name; every vendor file names its
library by its path in the store, and a loader of 64 bits skips a library of 32 bits.
