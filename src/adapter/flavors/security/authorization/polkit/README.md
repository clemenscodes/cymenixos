# Polkit

The adapter `polkit` of the port `flavors.(flavor).security.authorization`, the translation of the
grants of the platform Linux. It runs `polkitd` as a service on the bus of the system, as the
account `polkituser`, once the bus runs, and the service is ready once `polkitd` owns its name
`org.freedesktop.PolicyKit1` on the bus, a readiness of the variant `bus_name` that the init
checks with the probe of the bus, so a service that waits for it never makes the bus start a
second `polkitd` that fails. It and every provider it receives are programs of the generation, so their
actions appear at `/usr/share/polkit-1/actions` and their rules at `/usr/share/polkit-1/rules.d`,
where the polkit of the platform reads them. Its agent helper is a privileged program at
`/usr/lib/polkit-1/polkit-agent-helper-1`, and so is `pkexec` at `/usr/bin/pkexec`, which runs a
program as another account once polkit allows it.

It depends on the factors and the login of its flavor, and it offers the access to devices in the
channel `devices` and the memberships of groups in the channel `root` of the interface `linux`,
beside its service in the channel `services`, its policy in the channel `bus` and its service
`polkit-1` in the channel `authentication`. It translates every effective grant of the flavor, every grant of an account and every
need a service offers for its service account, and the interface records each with its
principal, its resource, its kind, its actions, the role it comes from, the description of its
condition and its mechanisms:

- `polkit_rule`: a grant of an action that a realization covers through the identities of the
  actions of polkit, which the adapter of the service offers, such as `network_connections`,
  `realtime_scheduling`, `smart_card`, `removable_storage`, `power` and the service endpoint
  `hypervisor`, allows those actions of polkit to the account of its principal, and a grant of `machine_authority.act` allows every action. Its condition becomes the test of the rule: `presence` an active local
  session of the subject, `origin_seat` a local one, `origin_network` one that is not local, and
  an `authentication` requests that the subject authenticate itself, through the service `polkit-1` of
  the stack, before polkit allows the action, every time unless the setting
  `confirmation.retention` of the adapter is `true`, `false` by default, which lets polkit
  retain the authentication for a short while. Where the policy of an `authentication` of a rule
  requires two factors or more, the service `polkit-1` requires every factor that applies to it
  beside the password, for every rule, and otherwise either suffices. polkit tests `presence` and both origins only where
  the login of the flavor states that it knows the active local session; an `authentication`
  is enforced only where the whole grant requires it, alone or in conjunctions. Every other
  condition is an enforcement absence that names polkit.
- `device_group`: a grant without a condition of a device kind of `src/core/permission` that
  no realization covers, such as `graphics`, `audio` or `hardware_virtualization`, becomes an access of its account
  to the devices of that kind, which the adapter offers in the channel `devices`;
  the device manager makes the account a member of the group of those devices.
- `session_access_control_list`: such a grant bound to `presence` becomes an access with the
  device marker the login of the flavor offers in the channel `login` of the interface `linux`,
  so the login hands the devices to the active local session. The login hands them to the active local session of every account, so a kind
  that one account reaches through `presence` is reached by every account that has an active
  local session; a login that states no presence or offers no device marker, and every other
  condition, is an enforcement absence that names this mechanism.
- the mechanism of an elevation: a grant of `machine_authority.act` that a realization through an
  elevation covers, such as the one an adapter of `flavors.(flavor).security.privilege_elevation`
  offers, makes its account a member of the group `confirmation` of that elevation where its
  condition names an `authentication`, of its group `conjunction` where the policy of that
  `authentication` requires two factors or more, and of its group `passage` where it names none,
  beside its rule of polkit, which the machine authority retains whatever realizes it, and every
  condition the mechanism of the elevation cannot enforce is an enforcement absence that names it.

- `group`: an action of a resource that a realization the adapter of an endpoint offers
  covers through a group, such as `container_engine.administer` through the group `docker`, makes
  the account of the grant a member of that group, and every condition of such a grant is an
  enforcement absence that names `group`, since a static group enforces none.

- `bus_policy`: an action of a resource that a realization covers through the messages of the bus,
  such as `bluetooth.use` through the messages of bluez that use its devices, becomes an access of
  the account of the grant to exactly those messages, which the adapter offers in the channel
  `bus`, and every condition of such a grant is an enforcement absence that names
  `bus_policy`, since a policy of the bus enforces none.

- `file_access_control_list`: a grant of a tree of files, a resource of `file_tree` with its path,
  becomes an access of the account of its principal to that tree, `rX` for `read`, `w` for
  `write` and `x` for `execute`, which the program `file-tree-access` in the phase `transition` of every activation writes as
  POSIX ACLs through the script of `trees` with the rights of the owner of the tree, the account
  that owns it or root for a tree of the machine; every condition of such a grant is an enforcement
  absence that names this mechanism.

A need whose service realizes it itself names its mechanisms, such as `capability` or
`firewall_opening`, and the interface records them, while the adapter realizes nothing for it.
A grant of a resource no mechanism of the platform realizes, such as an action of a service
endpoint whose adapter states no realization of it, is a mechanism absence for each of its
actions. The adapter names no action of polkit of any service itself: every identity of an action
comes from the realization the adapter of its service offers, so a grant of `power` needs the
realization of the login of the flavor, and a grant of `time` is an absence until an adapter
realizes it.

The real file `/etc/polkit-1/rules.d/10-grants.rules` contains a rule for every grant, in the order
of the grants, and as its last rule one that refuses every action a realization names to every subject but root, so an action of a resource is allowed exactly where a grant allows it, whatever
the defaults of its service. No rule names a group, and no account is an administrator beside
its grants.

Its implementation also yields an error for every factor that a condition `authentication` of a
grant names and that is no entry of the factors of the flavor, through `factor_errors`, and an
error for every escalation a service needs whose service account the operator has not
acknowledged, through `need_errors` of `src/core/permission`.

It reads the providers, the needs and the realizations the selected adapters offer in the channel
`authorization` of the interface `linux`.
