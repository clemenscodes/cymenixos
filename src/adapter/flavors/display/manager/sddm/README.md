# SDDM

The adapter `sddm` of the port `flavors.(flavor).display.manager`: the display manager SDDM, built
for Qt 6 with the `packages` of its `greeter`, the packages its greeter needs, as the service
`sddm`, and its configuration `/etc/sddm.conf`. The greeter runs as the account `sddm`, whose state
directory `/var/lib/sddm` every activation gives to it, on the display `server` of the settings,
`wayland` by default or `x11`, whose X server the adapter names by its path in the store, with its scaling for a display whose `pixel_density` is
`high_density` instead of `normal_density`; on Wayland its compositor is weston as a kiosk, with
the `keyboard` of the settings, run from the store and never a program of the hierarchy, so the
greeter lists no session of weston beside the sessions of the flavor. Its `theme` names the theme by its `name` and the theme of the
`cursor`, and its `packages` provide the themes and the faces below `/usr/share/sddm` and
`/usr/share/icons`. The sessions come from `/usr/share/wayland-sessions` and
`/usr/share/xsessions`. SDDM depends on the login of its flavor, its service starts only once the services of that login
are ready, and halt and reboot go through
the actions `shutdown` and `restart` its interface states; a login that states no actions is an
error at the adapter. SDDM also depends on the userland of its flavor, and its greeter hides
every account whose shell is the `refusal` of the userland, the shell of an account that never
logs in.

The services of the authentication are `sddm`, the login, which keeps the record of the last login,
`sddm-greeter`, the greeter, which only the account `sddm` passes without a password, and
`sddm-autologin`, the automatic login of the account the `automatic_login` of the port names,
into the session whose file is the `desktop_entry` of its `session`, once or, where its
`repetition` is `repeated_login` instead of `single_login`, again after every logout, which passes
every account from identifier 1000 on. The greeter, `sddm-greeter`, admits the account
`sddm` alone without a password, and the automatic login every ordinary account, both through the
admission `passage`, which the stack of authentication turns into its own format. The bus receives
the policy of SDDM.

Where the flavor has a locale, the service `sddm` starts with `LANG` set to its `language_tag` and
`LOCALE_ARCHIVE` to its `archive`, so SDDM and its greeter speak the language of the flavor instead
of the locale `C`.
