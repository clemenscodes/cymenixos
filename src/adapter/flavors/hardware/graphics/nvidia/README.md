# NVIDIA

The adapter `nvidia` of the port `flavors.(flavor).hardware.graphics.(device)`: the driver of NVIDIA
for a graphics card of NVIDIA, with the open modules of its kernel, as `hardware.nvidia` of NixOS
sets it up, without a unit of systemd and without a path of NixOS. Its setting `branch`, `latest` by
default, names the branch of `nvidiaPackages` of nixpkgs, such as `production` or `beta`, and the
kernel and the root take the same branch, so the module and the libraries always share their
version.

- The kernel of the flavor builds the set `nvidiaPackages.<branch>.open` for its own kernel, with
  the patches of `kernel_module.patches` added, loads `nvidia`, `nvidia_modeset`, `nvidia_drm` and
  `nvidia_uvm` once the machine started, loads `nvidia_uvm` after `nvidia` through a `softdep`,
  refuses `nouveau`, `nova_core` and `nvidiafb`, and starts with `nvidia-drm.modeset` and
  `nvidia-drm.fbdev` at 1 where the `modesetting` and the `framebuffer` of its `display` are
  true, as by default, so a compositor of Wayland finds the kernel modesetting of nvidia,
  and at 0 where they are false.
- The devices receive the rules of `devices`, which create the device files `/dev/nvidia*` through
  `nvidia-modprobe` once each module loads, one for every card the driver lists.
- The root writes the driver with its outputs `out`, `bin` and `firmware`, since the package
  installs its programs alone by default: its programs such as `nvidia-smi`, its firmware of the
  GSP, which the open modules load from `/usr/lib/firmware/nvidia`, and the external platforms of EGL for GBM
  and Wayland, `egl-gbm`, `egl-wayland` and `egl-wayland2`, at the paths of the FHS: the libraries
  below `/usr/lib`, the vendor files of EGL and Vulkan below `/usr/share/glvnd/egl_vendor.d` and
  `/usr/share/vulkan`, the external platforms below `/usr/share/egl/egl_external_platform.d`, where
  libEGL of nvidia reads them, and the backend of GBM at `/usr/lib/gbm`, where libgbm looks. The
  vendor of OpenCL is `/etc/OpenCL/vendors/nvidia.icd`, where ocl-icd reads it. `LD_LIBRARY_PATH`
  of every session names the libraries of the driver in the store, since libglvnd loads
  `libGLX_nvidia.so.0` by its name. No external platform of X11 is written, since no flavor runs X.

Where its setting `i686` is true, the libraries of 32 bits of the driver and the external platforms
of i686 join through `linux.i686_layout` of the platform, at `/usr/lib32` and below `/usr/share`
under names of their own, and `LD_LIBRARY_PATH` names those libraries too, so a game of 32 bits,
such as the client of Steam, finds the driver.

Where its setting `persistence` is true, an invocation of the phase `transition` turns on the mode
of persistence of every card with `nvidia-smi --persistence-mode=1`, which runs after the phase
`start` has loaded the modules and again at every switch, where the mode is already on, so
the driver retains the state of a card while no program uses it. `nvidia-persistenced` serves the same
purpose as a daemon, but it always forks into the background and so runs under no supervisor of
the init.

Its interface states `LD_LIBRARY_PATH` as its `session_variables`, the `presence` of Vulkan, and
the program `graphics-load` of `load.sh` as the command of the `load`: it reads the name, the
driver, the utilization, the memory, the temperature, the power, the fan and the clocks of the
first card through `nvidia-smi` and prints them as the JSON of the port, `warning` from a
utilization of 50 percent or 70 degrees and `critical` from 80 percent or 85 degrees, and a text
`GPU N/A` where `nvidia-smi` reads nothing.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `drivers`, `devices` and `root` of that interface, each a
list of values in the structure of its channel.
