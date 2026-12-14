# Probe

`cymenixos.linux.probe { name; expectation; text; runtime_inputs; readiness; repetition; }`: a
probe of the channel `probes`, which an adapter offers about itself, so the check of a machine
learns from the adapter what works once the adapter realized it. `text` is the shell text of the
program of the probe, with coreutils, grep, procps, util-linux and the `runtime_inputs` on its path, which exits with the
status 0 once what the adapter realized works and otherwise prints one line `probe: ` with what is
wrong; the program is `<name>-probe`, the underscores of the name turned into dashes. The probe
reports `expectation`, marks the readiness of the machine where `readiness` is true, false by
default, and repeats until it passes where `repetition` is true, as by default.
