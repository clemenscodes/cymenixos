# Virtual machines

- `hugepagesz=2M` defines the pool of huge pages and reserves none. vanix reserves the pages of a
  guest at its start and frees them at its end, so the host has its full RAM while no guest runs.
- Transparent huge pages are off, because their compaction competes with the processors of a guest and
  causes sudden latency.
- The hook of libvirt sets the governor of the isolated cores to `performance` while a guest runs, so
  the host does not slow them down within a frame, and to `schedutil` afterwards.
