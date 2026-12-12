# Waydroid

The adapter `waydroid` of the port `flavors.(flavor).virtualization.android`, with the waydroid of
its `package`, by default the one of nixpkgs that writes its rules for nftables, since the platform
lets no rule of iptables run. That is a fact of the platform, not of the firewall of the flavor: the
adapter contributes its bridge to the firewall, so it never depends on the firewall, which would be
a cycle. Its container runs on LXC, which the package brings.

The container is the service `waydroid` of the init. Before it starts the container, the program
of `container_start.sh` checks for `/var/lib/waydroid/waydroid_base.prop`, which exists once the
images of Android are installed with `waydroid init`. Where it exists, the program renews the
configuration of the container with `waydroid upgrade --offline`, which chooses the render node of
the graphics anew, and writes the `display` of the port into that file: its `density` as
`ro.sf.lcd_density` and its `size` as `persist.waydroid.width` and `persist.waydroid.height`.
It writes the language tag of the locale of the machine without its codeset, in the form of BCP 47
such as `de-DE`, as `persist.sys.locale`, and the name of its time zone, such as `Europe/Berlin`,
as `persist.sys.timezone`. A value the port leaves out, a locale or a time zone the flavor does not
state, and one the exception `region` declines stay as Android chooses them.

The bus of the system knows the container through the policy of the package, the kernel receives
`psi=1`, so Android reads the pressure of its resources, and the hierarchy receives the real file
`/etc/gbinder.d/waydroid.conf`, the text of `foreign_code/waydroid.conf`, which names the protocols
of the binder devices, with `/var/lib/waydroid`, the state of the container, and `/var/lib/misc`,
where its network keeps its leases. The adapter hands the firewall its bridge `waydroid0`, whose
addresses and names the firewall admits for Android on that interface alone.
