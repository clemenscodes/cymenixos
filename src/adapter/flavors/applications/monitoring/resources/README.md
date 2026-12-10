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
