# SDDM

The adapter `sddm` of the port `flavors.(flavor).display.manager`: the display manager SDDM, built
for Qt 6 with the `packages` of its `greeter`, the packages its greeter needs, as the service
`sddm`, and its configuration `/etc/sddm.conf`. The greeter runs as the account `sddm`, whose state
directory `/var/lib/sddm` every activation gives to it, on the display `server` of the settings,
`wayland` by default or `x11`, whose X server the adapter names by its path in the store, with its
scaling for a display whose `pixel_density` is `high_density` instead of `normal_density`. On
Wayland its compositor is weston as a kiosk, run from the store and never a program of the
hierarchy, so the greeter lists no session of weston beside the sessions of the flavor.

The greeter types and points as the input of its flavor states: SDDM depends on the keyboard of
its flavor, `flavors.(flavor).input.keyboard`, and on its pointer,
`flavors.(flavor).input.pointer`, each the one every user shares through
`core.appearance.shared_interface`, since both are roles of every user and the greeter serves them
all, and the configuration of weston
names the model, the layout, the variant, the options and the repetition of the keyboard, and the
tapping, the hand, the suppression while typing, the emulation of the middle button, the
acceleration and the direction of scrolling of the pointer, each where the input states it. The
exception `input` of the port is laid over each through `core.concern`, so the greeter types with
another model or other options than the desktop, and an exception that declines the keyboard or
the pointer, or one the users do not share, leaves it to weston. Weston has no method of a click,
so the greeter keeps the one of the device. Without a keyboard and a pointer, weston keeps its
own.

Its `theme` names the theme by its `name`, none by default, and its `packages` provide the themes
and the faces below `/usr/share/sddm` and `/usr/share/icons`. Where it names no theme and the theme
of the flavor, `flavors.(flavor).appearance.theme`, is of the family `catppuccin`, the greeter is
the theme of that family in `families`, `catppuccin-sddm` by default, built for the variant and
the accent of the theme and named `catppuccin-<variant>-<accent>`, with the family and the size
of the font of text of the flavor where it has one. Where the flavor has a cursor,
`flavors.(flavor).appearance.cursor`, its name and its size are `CursorTheme` and `CursorSize`, and
its package is a program of the hierarchy, since the greeter runs as the account `sddm`, which
reads no home; where the flavor has a font of text, `Font` names its family and its size. Each
reaches SDDM through `core.concern` with the exception `appearance` of the port, so an exception
overrides a value or declines a concern, and without them SDDM keeps its own. The sessions come from
`/usr/share/wayland-sessions` and `/usr/share/xsessions`. Its `accounts` state the range of the
`identifiers` of the accounts the greeter lists, its `minimum` and its `maximum`, each the bound
SDDM keeps by itself unless the setting states one. Where the `memory` of the port states the
`account` or the `session`, `RememberLastUser` or `RememberLastSession` follows it; without it,
SDDM remembers both, as by itself. SDDM depends on the login of its flavor, its
service starts only once the services of that login are ready, and halt and reboot go through the
actions `shutdown` and `restart` its interface states; a login that states no actions is an error
at the adapter. SDDM also depends on the userland of its flavor, and its greeter hides every
account whose shell is the `refusal` of the userland, the shell of an account that never logs in.

The services of the authentication are `sddm`, the login, which keeps the record of the last login,
`sddm-greeter`, the greeter, which only the account `sddm` passes without a password, and
`sddm-autologin`, the automatic login of the account the `automatic_login` of the port names, into
the session whose file is the `desktop_entry` of the `start` of the session its `session` names, once or, where its `repetition` is
`repeated_login` instead of `single_login`, again after every logout, which passes every account
from identifier 1000 on. The greeter, `sddm-greeter`, admits the account `sddm` alone without a
password, and the automatic login every ordinary account, both through the admission `passage`,
which the stack of authentication turns into its own format. The bus receives the policy of SDDM.

Where the flavor has a locale, the service `sddm` starts with `LANG` set to its `language_tag` and
`LOCALE_ARCHIVE` to its `archive`, so SDDM and its greeter speak the language of the flavor instead
of the locale `C`.
