# Windows

There are three guests: `win11-install` without a GPU and with the ISO of the VirtIO drivers,
`win11-display` with the GPU, a virtual display and VNC, and `win11` with the GPU and Looking Glass. Start
`win11-install` first, because Windows needs the VirtIO drivers for its disk before `win11`
starts from it.

- VMX is hidden, because Windows would otherwise turn on Hyper-V, which slows down games.
- SPICE remains even with the GPU, because Looking Glass uses it for the clipboard and the keyboard.
- Huge pages of 2 MB make the page tables small and the frame times even. The host must have enough
  of them free.
- The disk has an I/O thread of its own, and the threads of QEMU run on processors that are not
  isolated, so neither interrupts a processor of the guest.
