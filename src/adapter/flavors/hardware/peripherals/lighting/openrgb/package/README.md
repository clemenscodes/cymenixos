# Package

OpenRGB, patched so that its code enforces its allowlist of detectors, beside its
settings. Upstream, a detector that the settings do not name is enabled, and after its first run
OpenRGB writes every missing detector back as enabled, so a new detector of an update would probe
the buses on its own. The patch disables every detector the settings do not name, and removes the
hooks before the detection, which reset devices of Razer and Roccat, and the dynamic detectors,
which scan for QMK keyboards, since upstream runs both whatever the settings state. Only the
detectors the settings name ever reach the hardware.
