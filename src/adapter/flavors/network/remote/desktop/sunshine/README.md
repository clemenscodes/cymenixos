# Sunshine

The adapter `sunshine` of the port `flavors.(flavor).network.remote.desktop`: Sunshine, the host
of game streams that Moonlight reaches, as the service `sunshine` of the init of the flavor. It
captures the display through kernel mode setting, below every session, encodes it on the
graphics of the machine, and creates the input devices of the client, its keyboard, its mouse and
its game controllers, through `uinput` and `uhid`. It streams the sound of the user in front of
the machine, from the sound server of that user. It offers its service in the channel `services`
and its programs, account and the invocations of the phase `transition` in the channel `root` of the interface `linux`.

## Dependencies

The adapter depends on the login of its flavor, `flavors.(flavor).session.login`, whose presence
names the account of the active local session, so it reaches what that account owns in front of
the display, and it reads the socket of the sound server of every user of its flavor, which that
server offers in the channel `audio` of the interface `linux`, so it reaches the sound of the
account in front of the display without knowing the adapter of the server. It also depends on
every graphics device of its flavor, `flavors.(flavor).hardware.graphics.(device)`, whose interface
states the variables its drivers give every session, and on the region of every user of its
flavor, `flavors.(flavor).region`, whose language it gives its own interface.

## Settings

`region` is the exception of the concern of the region, the structure of `src/core/region`: a
stated field replaces that field of the region, such as `language.code`, and `null`
declines the region, so Sunshine retains the language it has by default.

`pairing`, none by default, states three secrets, which the adapter offers
as the secrets `sunshine/state`, `sunshine/certificate` and `sunshine/key` in the channel `secrets` of
the interface `linux`: `state`, the state of
Sunshine with its account of the web interface and the clients it has paired, `certificate`,
its certificate, and `key`, the key of that certificate, such as
`pairing = { state = ./state.age; certificate = ./certificate.age; key = ./key.age; };`. Where it is stated, an invocation of
every transition writes them in the configuration of the service account, so a machine installed anew
retains its pairings and no client pairs again. Without it, Sunshine creates its own on the first
start, and every client pairs anew.

`web_interface`, none by default, names the `account` of the web interface of Sunshine and its
`password`, the secret of the password, such as
`web_interface = { account = "alice"; password = ./password.age; };`. The adapter offers the
password as the secret `sunshine/web_interface_password` of the machine in the channel `secrets`,
and an invocation of every transition, after the state is written, reads it from
where the adapter of the secrets writes it and runs `sunshine (configuration) --creds` with the account and
the password as the service account `sunshine`, with its home as `HOME` and the same
configuration file as the service, so Sunshine writes the credentials into its state.

## What its service needs

The identity of the service is the service account `sunshine`. The adapter offers its five needs,
in the terms of the section "Permissions" of `docs/ARCHITECTURE.md`, in the channel
`authorization` of the interface `linux` as values of `need` of `src/core/permission`. It requires
a selected adapter that reads that channel, so a machine with Sunshine whose flavor states no
authorization is an error at
`flavors.<flavor>.network.remote.desktop.adapters.sunshine.realization.authorization`, beside the
error of its login at `flavors.<flavor>.session.login.realization.authorization`.

| Need | What it reaches | Escalation |
|---|---|---|
| `graphics.capture` | what the display of the machine shows, whichever session draws it | yes: the capture through kernel mode setting needs the capability `cap_sys_admin`, which equals the authority of the machine |
| `input_devices.read` | every input device of the machine, which the groups `input` reaches | yes: whoever reads every input device reads every keystroke |
| `input_device_creation.create` | input devices that act in the session the display shows | yes: an input device acts in every session, the operator's among them |
| `network.listen` | the ports of Sunshine, which the firewall opens | no |
| `audio.use` | the sound server of the account of the active local session | no |

The operator acknowledges every escalation at
`flavors.(flavor).security.authorization.service_accounts.sunshine.acknowledgement` with
`machine_authority`, the acknowledgement of `src/core/permission`. Without it, the adapter of the
authorization refuses each escalation at the path of that acknowledgement, with the resource kind
and the action that equals the authority of the machine.

```nix
flavors.desktop = {
  network.remote.desktop.adapter = [ "sunshine" ];
  security.authorization = {
    adapter = "polkit";
    service_accounts.sunshine.acknowledgement = permission.acknowledgement.machine_authority;
  };
};
```

## How Linux grants them

- `graphics.capture`: the service starts through `setpriv` as `sunshine`, with its groups, a
  bounding set of `cap_sys_admin` alone and that capability as an ambient one, so the capture of
  kernel mode setting works. Every program the service starts receives that capability as well,
  which the acknowledgement covers, and no other capability reaches the service or its programs.
  The groups `video` and `render` reach the cards and the render nodes of the graphics.
- `input_device_creation.create`: the adapter offers the modules `uinput` and `uhid` in the channel
  `early`, so the initramfs loads them, and the rules of `foreign_code/sunshine.rules` in the
  channel `devices`, a file in the format of udev: the group
  `uinput` owns `/dev/uinput` and the group `input` owns `/dev/uhid`, both with the mode 0660, and no account reaches them
  through its session, unlike the rules of the package, so no account receives the escalation in
  silence. The game controllers Sunshine creates belong to the group `input` and to the account of
  the active session, so a game of that account reads them.
- `network.listen`: the channel `firewall` opens the ports of TCP 47984, 47989, 47990 and 48010, and the
  ports of UDP 47998, 47999, 48000, 48002 and 48010.
- `audio.use`: the service starts through the program `sunshine-sound`, which runs as root before
  `setpriv`. It requests the account of the active local session from the program
  `account_program` of the presence of the login of the flavor, and waits until one is active. It
  finds the socket of the sound server of that account in a table of every user of the flavor,
  built from the `socket` that the sound server of that user offers in the channel `audio`, such
  as `pulse/native`, below the runtime directory of the account, `paths.runtime_directory` of the
  platform and its identifier, so the adapter knows no sound server. It waits until the server
  listens at that socket, gives the account `sunshine` the search of the runtime directory and of
  the directory of the socket and the use of the socket through POSIX ACLs, and names the socket
  in `PULSE_SERVER`, so Sunshine streams the sound of that account. It sets each ACL through
  `setpriv` with the rights of that account, which owns all three, and with `setfacl --physical`,
  which follows no link, so a link the account writes in its runtime directory reaches nothing but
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

The service of Sunshine receives the environment of the session: every session variable the root
of its flavor offers, which `/etc/environment` contains as well, read from the channel `root`, such as
`CUPS_DATADIR` of the printing, and the variables that the interface of every graphics device of
its flavor states, `session_variables` of `flavors.(flavor).hardware.graphics.(device)`, each
variable once where a device offers it in the root too, merged through `session_environment` of
the platform, which joins the values of a variable with a separator and refuses two values of one
without. So Sunshine finds the drivers of the graphics through `GBM_BACKENDS_PATH` and
`LD_LIBRARY_PATH`, every program it starts for a client finds what the session finds, and it reads
no file of the root. Without the variables of the graphics its capture creates no device of GBM,
since libgbm of nixpkgs looks for its backends below `/run/opengl-driver` alone.

## Its language

The web interface of Sunshine speaks the language of the region of its users,
`flavors.(flavor).region`: where every user of the flavor states the same `language.code`, the
`sunshine.conf` that an invocation of every transition writes in the configuration of the service
account, before the files of its state, states that `locale`. Where the users disagree, or its
setting `region` declines the region with `null`, the file states no `locale`, and Sunshine retains
its own language, English. The service and `sunshine --creds` both name that file as the first
argument of `sunshine`. A stated `language.code` in that setting replaces the one of the
region.

## State

The home of `sunshine` is `/var/lib/sunshine`, which every transition creates, together with
`.config`, `.config/sunshine` and `.config/sunshine/credentials` below it, with the mode 0700 and
the service account as its owner, and then makes every file below it writable for its owner with
`chmod --recursive u+w`. Sunshine copies its default `apps.json` from its read only assets in the
store where the file is missing, so a copy can never stay read only and block Sunshine later. Sunshine retains its configuration, its credentials, its
certificate and the clients it paired below `.config/sunshine` there. An account sets them through
its web interface on the port 47990, where the first visit chooses the name and the password of
its administration.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.

Where it writes a pairing, it offers the probe `sunshine_pairing` in the channel `probes`, which expects every file of the pairing to belong to `sunshine` with the mode 0600 and its certificate to contain a certificate.
