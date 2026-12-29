# Distro lab

Every distribution with an installer has three guests that share one qcow2 disk and one UEFI nvram:

| Guest | Purpose |
|---|---|
| `<name>-install` | starts the ISO, with SPICE |
| `<name>-setup` | starts the installed system, with SPICE and without the GPU, to install the driver |
| `<name>` | the RTX 3080 (03:00.0 and 03:00.1), no virtual display, keyboard and mouse through evdev |

Only the first contains the ISO. The installer leaves its entry in the shared nvram, and OVMF prefers
it to the order of the devices, so the other guests would start the installer again. OVMF runs without
Secure Boot, because some distributions have unsigned kernels.

A distribution with a finished image has only `<name>`. Its disk is an overlay that every start of
libvirtd creates again, so the image never changes. The identifiers of the guests are computed from
their names. Files in `shareDir` are available in a guest through
`sudo mount -t virtiofs share /mnt`, which needs shared memory.

## Keyboard and mouse

Alt+SysRq+E, or `ssh <host> distrolab-release` from another device, returns the keyboard and the mouse
to the host. The second stops the guest with the GPU.

- xremap takes the real keyboard and emits a virtual one, so the guest needs the virtual one. A rule of
  udev names it `/dev/input/xremap-kbd`.
- The mouse has different names by cable and by radio, so a rule names it `/dev/input/distrolab-mouse`.
- The guest has a USB mouse as well, because many guests never activate the PS/2 mouse that receives
  the movement.

## Picture and sound

The GPU renders into the Elgato 4K Pro, and `distrolab-view` shows its picture.

- GStreamer captures through `v4l2src` with `io-mode=mmap`. mpv and ffmpeg fail on this card, and it
  does not support DMABUF. `sync=false` shows each frame at once. The card itself delays the picture by
  some frames.
- The viewer is a script in the session of the user, because a service had no sound. WirePlumber leaves
  the sound of the card alone, so `alsasrc` can open it, and a loop starts `alsasrc` again when the
  signal ends.
- Never end a capture with SIGKILL: the DMA of the card then hangs until it loses its power. The script
  sends SIGINT and later SIGTERM, and first ends the leftovers of an earlier view in the same way.
- Without a signal the window could not be closed, so the script asks the card for its signal and ends
  the capture after some seconds without one.
- The guests with SPICE have an ich9 sound card whose sound goes to the viewer of SPICE.
