# Waydroid

- `waydroid init` pins the render node once, but the numbers of the nodes change with the GPUs. Mesa
  cannot use the node of NVIDIA, and the screen remains black. Every start of the container therefore
  lets Waydroid select the node again with an offline upgrade, which downloads nothing.
- A broken session restarts the services of Android forever. `lxc.prlimit.core = 0` prevents a core
  dump of each crash, and `crashWatchdog` stops a session with too many crashes in a short time. Only SIGABRT and
  SIGSEGV count, because SIGKILL is part of a restart.
- A second cage on the same session waits forever, so `waydroid-ui` focuses the existing window instead.
- The integrated GPU of AMD does not raise its clock under Android, so the script sets it to `high`
  during a session and restores it afterwards.
- cage ignores the request to close its window while its command runs. The entry "Stop Waydroid" ends the
  session, then cage ends, and the script restores the GPU. A hook also ends the session when the
  window closes, because the next cage would otherwise show nothing.
- cage names every window `wlroots`, so the rule also compares the title.
