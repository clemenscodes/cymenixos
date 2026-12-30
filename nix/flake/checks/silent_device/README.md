# Silent device

Runs the packaged OpenRGB against a simulated board of ASUS that never answers. `simulated_device.c` replaces
hidapi and offers the two interfaces of the board, the Aura controller and the lamp array.

OpenRGB opens the Aura controller alone, reports that it gave no reply and goes on, and ends right after SIGTERM. It ends
as fast while a read never returns.
