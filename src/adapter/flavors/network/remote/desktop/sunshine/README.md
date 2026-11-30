# Sunshine

The adapter `sunshine` of the port `flavors.(flavor).network.remote.desktop`: Sunshine, the host
of game streams that Moonlight reaches, as the service `sunshine` of the init of the flavor. It
captures the display through kernel mode setting, below every session, encodes it on the
graphics of the machine, and creates the input devices of the client, its keyboard, its mouse and
its game controllers, through `uinput` and `uhid`. It declares no settings of its own.

## What its service needs

The identity of the service is the service account `sunshine`. The adapter contributes its four
needs, in the terms of the section "Permissions" of `docs/ARCHITECTURE.md`, to the port
`flavors.(flavor).security.authorization` as values of `need` of `src/core/permission`.

| Need | What it reaches | Escalation |
|---|---|---|
| `graphics.capture` | what the display of the machine shows, whichever session draws it | yes: the capture through kernel mode setting needs the capability `cap_sys_admin`, which equals the authority of the machine |
| `input_devices.read` | every input device of the machine, which the groups `input` reaches | yes: whoever reads every input device reads every keystroke |
| `uinput.create` | input devices that act in the session the display shows | yes: an input device acts in every session, the operator's among them |
| `network.listen` | the ports of Sunshine, which the firewall opens | no |

The operator acknowledges every escalation at
`flavors.(flavor).security.authorization.service_identities.sunshine.acknowledgement` with
`machine_authority`, the acknowledgement of `src/core/permission`. Without it, the adapter of the
authorization refuses each escalation at the path of that acknowledgement, with the resource kind
and the action that equals the authority of the machine.

```nix
flavors.desktop = {
  network.remote.desktop.adapter = "sunshine";
  security.authorization = {
    adapter = "polkit";
    service_identities.sunshine.acknowledgement = permission.acknowledgement.machine_authority;
  };
};
```

## How Linux grants them

- `graphics.capture`: the service starts through `setpriv` as `sunshine`, with its groups, a
  bounding set of `cap_sys_admin` alone and that capability as an ambient one, so the capture of
  kernel mode setting works. Every program the service starts receives that capability as well,
  which the acknowledgement covers, and no other capability reaches the service or its programs.
  The groups `video` and `render` reach the cards and the render nodes of the graphics.
- `uinput.create`: the initramfs loads the modules `uinput` and `uhid`, and the device manager
  receives the rules of `foreign_code/sunshine.rules`, a file in the format of udev: the group
  `uinput` owns `/dev/uinput` and the group `input` owns `/dev/uhid`, both with the mode 0660, and no account reaches them
  through its session, unlike the rules of the package, so no account receives the escalation in
  silence. The game controllers Sunshine creates belong to the group `input` and to the account of
  the active session, so a game of that account reads them.
- `network.listen`: the firewall opens the ports of TCP 47984, 47989, 47990 and 48010, and the
  ports of UDP 47998, 47999, 48000, 48002 and 48010.

## State

The home of `sunshine` is `/var/lib/sunshine`, which every activation creates with the mode 0700
and the service account as its owner. Sunshine keeps its configuration, its credentials, its
certificate and the clients it paired below `.config/sunshine` there. A person sets them through
its web interface on the port 47990, where the first visit chooses the name and the password of
its administration.
