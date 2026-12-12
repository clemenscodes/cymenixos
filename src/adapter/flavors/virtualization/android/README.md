# Android

The port `flavors.(flavor).virtualization.android`, an `Option`: Android in a container on the
kernel of the flavor. Its node selects a list of adapters, each a runtime of Android, side by side,
such as Waydroid beside another runtime. The container runs as a service of the machine, and an
account starts its session of Android from its graphical session, where the apps of Android appear
as windows. Android needs the interprocess communication of its binder from the kernel, the pressure
of the resources the kernel reports, the graphics of the machine and a network of its own.

Its setting `display` states the display Android draws on: its `density`, in dots per inch, and its
`size`, its `width` and its `height` in pixels. Each is an integer, or none, as by default, which
leaves it to Android. Replacing the adapter, or changing a setting, costs an activation.

Android reads the locale and the time zone of the machine, `flavors.(flavor).identity.locale` and
`flavors.(flavor).identity.time_zone`, where the flavor states them, so its apps show the language
and the time of the machine. Its setting `region` is the exception of Android: its `locale`, the
structure `locale_exception` of the core `region`, and its `time_zone`, the structure
`time_zone_exception`, replace the values of the machine they state, and a `presence` of `absence`
declines either, so Android keeps what it chooses itself.

The container itself runs with the authority of the machine, and its administration, a shell
inside it or a new image, needs that authority as well, while an account only starts and stops its
own session. So the port hands nothing of the machine to an account and states no escalation.
