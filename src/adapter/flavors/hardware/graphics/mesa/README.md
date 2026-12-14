# Mesa

The adapter `mesa` of the port `flavors.(flavor).hardware.graphics.(device)`: the drivers of mesa,
the `package` of its settings, and every further driver of its `drivers`, such as
`intel-vaapi-driver`, as programs of the root. Their libraries appear below `/usr/lib` and
their vendor files below `/usr/share`, and every program of nixpkgs finds them at a path of the
FHS:

| Interface | How a program of nixpkgs finds its driver |
|---|---|
| EGL | libglvnd reads `/usr/share/glvnd/egl_vendor.d`, compiled into it, and each vendor file names its library by its path in the store |
| Vulkan | the loader reads `vulkan/icd.d` below every directory of `XDG_DATA_DIRS`, `/usr/share` by default |
| VA-API | libva looks in `/usr/lib/dri`, compiled into it |
| GBM | libgbm looks for its backends in `GBM_BACKENDS_PATH`, which names `/usr/lib/gbm` |
| GLX | libglvnd loads `libGLX_mesa.so.0` by its name, so `LD_LIBRARY_PATH` names the libraries of every driver by their path in the store |

The two variables belong to every session. `LD_LIBRARY_PATH` names the directories of the drivers
in the store and never `/usr/lib`, whose C library is not the one of the programs of nixpkgs.

Where the `drivers` of its `i686` name drivers of i686, such as the mesa of i686, programs of 32
bits find them as well, through `linux.i686_layout` of the platform: their libraries are at
`/usr/lib32`, where libva of i686 looks and `GBM_BACKENDS_PATH` names `/usr/lib32/gbm`, their vendor
files of EGL and of Vulkan are below `/usr/share` beside those of 64 bits, each named with `.i686`
before `.json`, and `LD_LIBRARY_PATH` names their libraries too. A loader of either width skips a
library of the other.

Its `kernel_driver` names the driver of the kernel for the graphics of the device, such as `amdgpu`
or `i915`, and starts it in the initramfs, whose `makeModulesClosure` adds the firmware that the
driver requests from the firmware of the flavor. The console of the start then shows the prompt of
the passphrase also where no firmware hands a picture to the kernel, as after a kexec, which skips
the firmware, or where the firmware sends its picture to no connected screen. Without it, the
driver starts only after the initramfs, and the screen stays black until then.

Its interface states the two variables as its `session_variables` and the `presence` of Vulkan,
since mesa ships the drivers of Vulkan for every device it drives, and no command of the load,
since mesa offers no tool that reads it.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `root` and `early` of that interface, each a list of values
in the structure of its channel.
