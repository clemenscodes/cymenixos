# Rescue shell

The program to which every program of invocations of the platform Linux hands its process once an
invocation fails, in the initramfs as in the activation. It needs nothing of the system it rescues: its `PATH` names the programs of
busybox alone, so `ls`, `head`, `ip` and `udhcpc` are there whatever the system brings.

It sets up every interface of Ethernet and asks DHCP for an address in the background, then starts
a shell with `setsid` and `cttyhack`, so the shell owns the terminal of the console and Ctrl-C
reaches its programs. Since the rescue is the first process of the machine, a shell that ends never
ends it, which would make the kernel panic: a new shell starts instead, and `reboot -f` restarts
the machine.
