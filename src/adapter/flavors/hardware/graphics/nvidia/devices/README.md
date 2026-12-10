# Devices

The rules of eudev of the adapter `nvidia`, `60-nvidia.rules`, made from
`../foreign_code/nvidia.rules` with the paths of their programs: once the module `nvidia` loads,
the program `nvidia-devices` of `devices.sh` creates the control device of the driver and one
device file for every card that `/proc/driver/nvidia/gpus` lists, through `nvidia-modprobe`, which
honors the mode of the device files the driver states; once `nvidia_modeset` or `nvidia_uvm` loads,
`nvidia-modprobe` creates its device file, and `/dev/char` exists for all of them.
