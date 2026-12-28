# Libvirt

The adapter `libvirt` of the port `flavors.(flavor).virtualization.hypervisor`, with the libvirt
of its `package`, the one the platform patches to the FHS by default, and the emulator of
`emulator.package`, QEMU of nixpkgs by default. Both are programs of the root, so the
definition of a guest names its emulator at `/usr/bin/qemu-system-x86_64`, a path every generation
retains. The link `/var/lib/qemu/firmware` leads to the descriptions of the firmware of the emulator
that `firmware_descriptors` rewrites, so a guest names its UEFI and the template of its variables
below `/usr/share/qemu` as well, and `/var/lib/qemu/vhost-user` to the descriptions of the
backends of the root, where libvirt finds virtiofsd.

What the hypervisor offers its guests follows from the `guests` of the port: the root of its flavor
receives swtpm for the `trusted_platform_module` and virtiofsd for the `directory_sharing`. For the
`device_redirection`, the helper of spice-glib is a privileged program at
`/usr/bin/spice-client-glib-usb-acl-helper` with the capability `cap_fowner`, and the
authorization knows its action, which polkit grants to the account that is present at its seat.

With the authority of the account, libvirt starts the daemon of an account once a program of the
account connects to `qemu:///session`, and the flavor runs no service for it.

With the authority of the machine, `libvirtd` and `virtlogd` run as services of the init with
`/usr/bin` as their path. libvirt reads its configuration below `/var/lib/libvirt`, the directory
of configuration the package of nixpkgs names, so the real file `qemu.conf` lives there, the text
of `foreign_code`: the emulator and swtpm run as the service account `qemu-libvirtd` in the group
`kvm`, which reaches `/dev/kvm`. The adapter writes no `libvirtd.conf` and no `network.conf`, so
libvirt retains its own defaults and names neither the adapter of the authorization nor the adapter
of the firewall: a daemon of the machine asks polkit for every connection to its socket, and its
networks take the first backend of the firewall libvirt finds on its own path, nftables before
iptables. The hypervisor offers its realizations in the channels `authorization` and `firewall` of
the interface `linux`, so it depends on neither, which would be a cycle. Where the port states no
`networks`, the adapter defines the network `default` of libvirt: the bridge `virbr0`, the gateway
`192.168.122.1/24` and the leases from `192.168.122.2` to `192.168.122.254`, started with the
hypervisor, and a declared map replaces it. Every network of the
`networks` of the port is the real file `/var/lib/libvirt/qemu/networks/<network>.xml`, its
definition with an identity and a hardware address of the bridge that follow from its name alone,
so every activation replaces it with the same definition, and a network whose `automation` is `true` is
linked below `autostart` there. The adapter offers the bridge of every network in the channel
`firewall`, and the firewall admits the addresses and names of the guests on that interface alone. Every activation
writes the definitions of the filters of the package that `/var/lib/libvirt/nwfilter` lacks,
through the program of `definitions.sh`, and leaves every filter it has alone.

## The hooks

The hooks that the adapters offer in the channel `hypervisor` run as the hook of QEMU in libvirt,
the real file `/var/lib/libvirt/hooks/qemu`, which every hypervisor of the machine installs, even
without a hook, since libvirt finds it only once at its start. It is the program of `guest_hooks.sh`, which
reads the tree of the hooks: a directory for every hook with its `devices`, and for each of its
`start` and `stop` the program, its arguments and its environment. libvirt hands it the name of the
guest, its operation, its phase and the definition of the guest. At `prepare` and `begin`, before
the guest takes its devices, it runs every `start`, and at `release` and `end`, once the guest has
released them, every `stop`, each hook only where it names no device or a device among the
devices on the bus of the guest that the definition names. A hook that fails stops the guest from
starting, so no guest takes a device that a program of the machine still retains open.

A hypervisor of the accounts runs no hook of the machine, so a hook it receives is an error at
its `authority`.

## The escalation

libvirtd queries polkit for every connection to its socket, so the grants of the resource
`hypervisor` in `flavors.(flavor).security.authorization` alone decide who reaches the guests of
the machine: the adapter offers the realizations of the resource in the channel `authorization`, the
action `org.libvirt.unix.monitor` for a grant of `use` and `org.libvirt.unix.manage` for a grant of
`administer`, whose definitions libvirt brings as a provider of the authorization, so the adapter
of the authorization knows no action of libvirt itself. No group administers the
hypervisor. `administer` is an escalation, since a guest receives every disk and every device
its administrator names, so every grant of it states the acknowledgement `machine_authority`.

The adapter retains no acknowledgement of its own: the acknowledgement of every grant of
`administer` is the only one. The emulator runs as the service account `qemu-libvirtd`, which
states its need `hardware_virtualization.use` to the authorization, realized through the group `kvm`.

```nix
flavors.desktop = {
  virtualization.hypervisor = {
    adapter = [ "libvirt" ];
    authority = "machine";
  };
  security.authorization.accounts.alice.grants = [
    (permission.grant permission.resources.hypervisor [ "administer" ] {
      acknowledgement = permission.acknowledgement.machine_authority;
    })
  ];
};
```

A hypervisor of the accounts hands nothing of the machine to anyone and needs no acknowledgement.

It requires the processor of the machine, `system.hardware.processor`, whose adapter offers the
module of the kernel for the virtualization of that processor, so a machine without one is an
error of the evaluation instead of a hypervisor whose machines run without acceleration.

It reads the hooks that the selected adapters offer in the channel `hypervisor` of the interface
`linux`. It offers its services in the channel `services` and its programs, files,
links, account and the invocation of the phase `transition` that writes its definitions in
the channel `root`.
