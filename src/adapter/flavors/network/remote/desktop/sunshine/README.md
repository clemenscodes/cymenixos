# Sunshine

The adapter `sunshine` of the port `flavors.(flavor).network.remote.desktop`: Sunshine, the host
of game streams that Moonlight reaches, as the service `sunshine` of the init of the flavor. It
captures the display through kernel mode setting, below every session, encodes it on the
graphics of the machine, and creates the input devices of the client, its keyboard, its mouse and
its game controllers, through `uinput` and `uhid`. It streams the sound of the user in front of
the machine, from the sound server of that user.

## Settings

`state`, none by default, names three files the machine keeps as secrets: `state_file`, the state of
Sunshine with its account of the web interface and the clients it has paired, `certificate_file`,
its certificate, and `key_file`, the key of that certificate. Where it is stated, a step of every
activation places them in the configuration of the service account, so a machine installed anew
keeps its pairings and no client pairs again. Without it, Sunshine creates its own on the first
start, and every client pairs anew.

## What its service needs

The identity of the service is the service account `sunshine`. The adapter contributes its five
needs, in the terms of the section "Permissions" of `docs/ARCHITECTURE.md`, to the port
`flavors.(flavor).security.authorization` as values of `need` of `src/core/permission`.

| Need | What it reaches | Escalation |
|---|---|---|
| `graphics.capture` | what the display of the machine shows, whichever session draws it | yes: the capture through kernel mode setting needs the capability `cap_sys_admin`, which equals the authority of the machine |
| `input_devices.read` | every input device of the machine, which the groups `input` reaches | yes: whoever reads every input device reads every keystroke |
| `input_device_creation.create` | input devices that act in the session the display shows | yes: an input device acts in every session, the operator's among them |
| `network.listen` | the ports of Sunshine, which the firewall opens | no |
| `audio.use` | the sound server of the account of the active local session | no |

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
- `input_device_creation.create`: the initramfs loads the modules `uinput` and `uhid`, and the device manager
  receives the rules of `foreign_code/sunshine.rules`, a file in the format of udev: the group
  `uinput` owns `/dev/uinput` and the group `input` owns `/dev/uhid`, both with the mode 0660, and no account reaches them
  through its session, unlike the rules of the package, so no account receives the escalation in
  silence. The game controllers Sunshine creates belong to the group `input` and to the account of
  the active session, so a game of that account reads them.
- `network.listen`: the firewall opens the ports of TCP 47984, 47989, 47990 and 48010, and the
  ports of UDP 47998, 47999, 48000, 48002 and 48010.
- `audio.use`: the service starts through the program `sunshine-sound`, which runs as root before
  `setpriv`. It requests the account of the active local session from the program
  `account_program` of the presence of the login of the flavor, and waits until one is active. It
  finds the socket of the sound server of that account in a table of every user of the flavor,
  built from the `socket` of the interface of `flavors.(flavor).session.audio` of that user, such
  as `pulse/native`, below the runtime directory of the account, `paths.runtime_directory` of the
  platform and its identifier, so the adapter knows no sound server. It waits until the server
  listens at that socket, gives the account `sunshine` the search of the runtime directory and of
  the directory of the socket and the use of the socket through POSIX ACLs, and names the socket
  in `PULSE_SERVER`, so Sunshine streams the sound of that account. It sets each ACL through
  `setpriv` with the rights of that account, which owns all three, and with `setfacl --physical`,
  which follows no link, so a link the account places in its runtime directory reaches nothing but
  what the account may change itself, and root never acts on a path the account controls. The
  adapter reads the
  `protocol` of every socket, and a socket of a protocol other than `pulseaudio`, which
  `PULSE_SERVER` cannot name, is a type mismatch at `audio.(user).socket.protocol` and stays out
  of the table. An account without a sound server gets a stream without sound. The program starts Sunshine as its child and requests the
  active account every second; once another account is active, or none, it ends Sunshine and
  itself, and the init starts the service anew for the account active then, so the sound follows
  the active account. A request for the active account that fails counts as such a change. The
  program ends Sunshine on every exit of its own, so a stop of the service, an error or a change
  of the account never leaves Sunshine running without it. A flavor whose login states no
  presence, such as `agetty`, or that states no login, leaves this need to no mechanism, and the
  adapter yields a mechanism absence at `login`.

The service starts after the service of the login of its flavor, since the program of the active
account asks that login, which answers only once it is on the bus of the system.

## Its environment

The service of Sunshine receives the variables that the interface of every graphics device of its
flavor states, `session_variables` of `flavors.(flavor).hardware.graphics.(device)`, merged as
`session_environment` of the platform merges them, so a variable with a separator joins the values
of every device. So Sunshine finds the drivers of the graphics through `GBM_BACKENDS_PATH` and
`LD_LIBRARY_PATH` as a session does, and reads no file of the hierarchy. Without them its capture
creates no device of GBM, since libgbm of nixpkgs looks for its backends below
`/run/opengl-driver` alone.

## Its language

The web interface of Sunshine speaks the language of the region of its users,
`flavors.(flavor).region`: where every user of the flavor states the same `language.code`, a step
of every activation places a `sunshine.conf` with that `locale` in the configuration of the
service account, before the files of its state. Where the users disagree, or the setting `region`
of the port declines the region with a `presence` of `absence`, no file is placed, and Sunshine
keeps its own language, English. A stated `language.code` in that setting replaces the one of the
region.

## State

The home of `sunshine` is `/var/lib/sunshine`, which every activation creates with the mode 0700
and the service account as its owner. Sunshine keeps its configuration, its credentials, its
certificate and the clients it paired below `.config/sunshine` there. A person sets them through
its web interface on the port 47990, where the first visit chooses the name and the password of
its administration.
