# Desktop

The port `flavors.(flavor).session.desktop`: the graphical session of an account, such as Hyprland.
Its roles live below it: the `panel`, which brings the launcher of applications, the
`night_light`, the color temperature and the brightness of the displays, the `notifications`, the `authentication` agent, which asks the account for a password where polkit
requests one, the `lock` with its screen and its idle timer, and the `capture` of the screen with
its screenshots, its recording and its colors.

A desktop needs the keyboard of its user, the concern `flavors.(flavor).input.keyboard`, so a
flavor that does not serve one is an error that names both sides. It also needs a grant of its user, `graphics.use`: every adapter of the desktop states this
need of its account in the channel `authorization` of the interface `linux` and requires a reader
of it, so the authorization refuses a user whose grants lack it with an error that names the user,
the desktop and the grant, and a flavor with a desktop and without an authorization is an error at
the `realization.authorization` of the desktop as well. It names no dependency on the authorization
nor on the bus of the system, `flavors.(flavor).services.message_bus`, since the authorization
reaches the bus before the desktop reaches the authorization: the authorization and the login of
the desktop offer their work in the channel `bus` and require a reader of it, so a flavor with
either and without a bus is an error too. It reads the
interface of its lock screen, `lock.screen`, the pointer of its user, the theme, the cursor and the
text font of the appearance, `flavors.(flavor).appearance.theme`,
`flavors.(flavor).appearance.cursor` and `flavors.(flavor).appearance.fonts.text`, each where the
flavor has one, and the terminals of its user, `flavors.(flavor).applications.terminal`, whose
default terminal names the command whose windows a compositor swallows, and a compositor for Linux
finds the class of those windows in `terminals` of the channel `desktop`. It names no dependency on
`flavors.(flavor).session.account_services`, which reads the homes of every user and would form a
cycle with it: the services of its roles reach that port through the home of their user.

Its settings state what an account decides about the session, whatever program fills it: the
`key_bindings`, each with its `chord`, the `modifiers` and the `key`, its `command`, its
`repetition`, true where it fires again while the key is down, and its
`lock_validity`, true where it stays active while the
screen is locked; the `start_commands`, which run once the session has started; the `lid`,
whose `display` names the connector of the display in the lid of a laptop, such as `eDP-1`, or
none; and the `wallpapers`, whose `collection` is a collection of pictures, such as a package of
them, that the desktop shows beside the directory `wallpapers` of the directories of the account, or
none, and whose `rotation` states the `interval`, a `duration` of
`cymenixos.process.structures`, after which the next wallpaper replaces the shown one, or none, so
the desktop shows one wallpaper at its start and retains it. Its `window_rules`, none by default,
each state the `class` of the windows they match, their `arrangement`, `tiled_window` by default or
`floating_window`, their `centering`, false by default or true where the window opens centered, and their
`opacity`, none by default.

The `chords` bind the actions of the compositor itself, which every compositor renders: each is a
chord with its `modifiers`, its `key` and its `repetition`, false by default or
true where it fires again while the key is down, and none is bound by default. The `window` has its
`fullscreen`, its `closure`, its `floating`, which toggles whether it floats, its `promotion` to
the main location of the layout, and its `movement` and `resizing`, each to the `left`, the `right`,
`up` and `down`; the `focus` moves in the same four directions; the `workspace` has a list of chords
for its `focus` and its `movement`, the first chord for the first workspace and so on, and its
`neighbours`, whose `focus`, `movement` and `wheel`, the wheel of the pointer that focuses, each
name the `previous` and the `next` workspace; the `pointer` has the chords that drag and resize a
window, `dragging` and `resizing`, while the pointer moves; the `session` has its `reloading`
and its `exit`; the `passthrough` enters and leaves the mode that hands every other chord to the
window with the focus, such as a virtual machine; the `scratchpad` moves the window with the focus
into a hidden workspace and back; and the `wallpaper` shows the next wallpaper.

The `layout` states its `arrangement`, the `master_arrangement` or the `dwindle_arrangement`, and
the `inner` and `outer` `gaps` between the windows, and the `decoration` the `size` of the
`border` and the `rounding` of the corners. The `focus` states in `pointer_following` whether it
follows the pointer; the `display` lists the `wake_events` that wake it
from its sleep, `key_press` and `pointer_motion`; and the `window` states the `increment` of its
`resizing`, which a chord of the resizing needs. Each of these values is none by default, which
leaves it to the compositor itself.

It depends on its roles: the dictation, `flavors.(flavor).applications.dictation`, the clients of
the mail, `flavors.(flavor).applications.mail.clients`, the agent of the authentication,
`authentication`, the captures of colors, recordings and screenshots, `capture`, and the panels,
`panels`, each optional or a map. Its adapter reads the `key_bindings` of their interfaces, of the
same form as its own, and the `agent` of the authentication as a start command, so the
screenshots, the panel and the recording bind their keys through their ports alone, and an agent
whose program must run inside the session itself, which polkit admits only from a process of the
session it registers for, starts through its port alone. A role for Linux offers the
`control_protocols` it requires, the sockets of the compositor, in the channel `desktop` of the
interface `linux`. Its setting `appearance` is the exception of
the appearance of `src/core/appearance`, which wins over the theme, the cursor and the text font of
the appearance of its user, and its setting `input` is the exception of the input of
`src/core/input`, which wins over the keyboard and the pointer of its user; each states a concern
as `null` to leave it to the compositor.

The desktop is a role of an account, and so is every port below it: its node in a flavor is the
value of the machine for every user, and `preferences.(user).session.desktop` states the choice of
one user, such as `preferences.alice.session.desktop.adapter`. Every adapter of the desktop and of
its roles writes the files and the programs of its user in the home of that user, in the
channel `home`.

Its interface states the `application` of `src/core/applications`, so a port of the machine that
lists the desktops of every user, such as a greeter, reads the `command` that starts the session
of a user, and the `display_protocol` of the session, `wayland` or `x11`,
which the toolkits and the browsers of its user read to choose the protocol their programs draw
with. The `power` of its `display` states the commands that switch every display off, its
`deactivation`, and on again, its `activation`, or none, so an idle timer switches the displays of
the session through the port alone. The port names no control protocol, the protocol over which a
role controls the compositor and follows its state, since every such protocol is a tool of one
system: the desktop structures of the platform Linux name them.

A panel reads no interface of the desktop, since it offers its key bindings in the channel
`desktop`, and the assembly orders every provider of a channel before its readers, so a role that
offers in the channel `desktop` and depends on the desktop is a cycle of the assembly. A role whose
program speaks a control protocol, such as a panel that shows the workspaces, offers that protocol
in the `control_protocols` of the channel `desktop` instead, and every adapter of the desktop
refuses through `control_protocol_errors` of `cymenixos.linux.structures.desktop` each required
protocol that differs from the protocol its compositor serves, so the check never reads the name of
an adapter.
