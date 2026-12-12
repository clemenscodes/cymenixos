# Resources

The port `flavors.(flavor).applications.monitoring.resources`, an `Option`: the programs in the
terminal that show a person the use of the processors, the memory, the disks and the network of the
machine, with every process and what it uses, and let the person end a process, a list of adapters
side by side: its node selects them by their names in `adapter`, such as `adapter = [ "btop" ];`,
and keeps the settings of each under `adapters.<name>`.

Every monitor reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one. Its setting `appearance` is the exception of the appearance for that
monitor: every field of the theme, the cursor and the fonts it states replaces that of the flavor
for that monitor alone, and none is stated by default.

Its setting `default_monitor` names one of the adapters it selects, or none, and the interface of
every monitor is its `application`, its command and its desktop entry, and whether it is the
`default` monitor, so a role that opens the monitor, such as a panel, reads the command of the
default monitor instead of a name of a program.

Every monitor reads the style of the key bindings of the keyboard of its user,
`flavors.(flavor).input.keyboard`, where the flavor has one: `vim_style` moves through the monitor
with the keys of vim and `standard_style` with those of the program. Its setting `input` is the
exception of the input of `core.input`: a style it states in `keyboard.bindings.style` wins over
the keyboard, its `keyboard.presence` of `absence` declines the keyboard, and a monitor left
without a style keeps the keys of the program.
