# Package

OpenRGB, patched so that its code enforces its allowlist of detectors, beside its
settings. Upstream, a detector that the settings do not name is enabled, and after its first run
OpenRGB writes every missing detector back as enabled, so a new detector of an update would probe
the buses on its own. The patch disables every detector the settings do not name, and removes the
hooks before the detection, which reset devices of Razer and Roccat, and the dynamic detectors,
which scan for QMK keyboards, since upstream runs both whatever the settings state. Only the
detectors the settings name ever reach the hardware.

`foreign_code/silent_device.patch` lets a silent device block nothing. A board of ASUS with the product 1AA6 offers two
interfaces: the Aura controller, usage page FF72, and a lamp array for Windows, usage page 59, which never answers a
request of Aura. Upstream opens both and reads without a limit, so the detection never ends, and a stop of the program
waits for it. The patch

- opens only the Aura controller of that board,
- limits every read of an Aura controller to one second, and reports and skips a controller that gives no reply. The
  second is a bound, not a measured reply time of the board,
- ends the program at SIGTERM without waiting for a detection that still runs.
