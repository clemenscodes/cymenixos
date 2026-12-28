# Absent service manager

The package that replaces systemd, `systemdMinimal` and `systemdLibs` in the package set
of the platform. It builds on no platform, and its build fails with an error that names the reason,
so a package that still reaches systemd fails at its evaluation instead of pulling systemd in.
