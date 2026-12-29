# OpenRGB

- The package enforces the list of detectors. Upstream treats a detector that is not listed as enabled
  and writes it into its settings, so a new one would access hardware after an update. The hooks before
  the detection and the dynamic detectors would run in any case, so the patch removes them.
- The rules of udev open exactly the stated devices for the account of the service.
- The hook of libvirt stops OpenRGB before a virtual machine takes one of the listed GPUs, because an
  open i2c bus blocks the release of the GPU by its driver. OpenRGB starts again afterwards.
- The commands talk to the servers through `openrgb-python`, because the command line of OpenRGB ends
  before its changes arrive.
- `rgb-on` applies `modules.rgb.onModes`, because some devices do not report their effect and a
  snapshot would restore black. `rgb-off` uses the stated look, or else Off, Direct in black or Static
  in black. Wireless devices lose frames of Direct, so a stated look comes first.
- Wireless devices of Lian Li ignore a change of color within the same effect, so the program sets
  another effect in between.
- `rgb-brightness 50`, `+25` and `-25` set a percentage of the range of each device. Some ranges count
  downwards.
- The graphical client connects to the local server by itself, so its settings name only the others.
- The settings of the server are written at every start, and its state in `/var/lib` persists.
