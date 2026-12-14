# Notification probe

The family `notification_probe`: what every service of the notifications of an account offers the
check of a machine in the field `probes` of the channel `home` of the interface `linux`, the panel
`quickshell` where it serves the notifications and the adapter `swaync` of
`flavors.(flavor).session.desktop.notifications`. Its `probes` takes the `account`, the
`service_name` the expectation names and the `owner_pattern` the command of the service matches,
and yields two probes: `notification`, which sends a notification as the account once the bus of
its session has an owner of `org.freedesktop.Notifications`, and `notification_service`, which
passes where that owner is the service and no second service of the notifications is activatable.
Every adapter reads it from `cymenixos.tree.families."flavors/session/desktop/notification_probe"`.
