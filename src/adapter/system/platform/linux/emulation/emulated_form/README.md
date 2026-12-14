# Emulated form

`emulated_form configuration`: the form a configuration takes in a machine that QEMU emulates, as
its adapters offer it about themselves in the channel `emulation` of the platform, so a check
names no adapter. It assembles the machine, reads every offer of every flavor and yields:

- `configuration { refusal }`, the configuration with the `settings` of every offer laid over the
  node of the adapter that offers them, every node whose adapter offers its `removal` left out,
  and, where `refusal` is true, the `settings` of the `refusal` of an offer laid over them as well,
  so the start refuses its key;
- `passphrase_prompts` and `refusal_reports`, every prompt at which a start asks for the passphrase
  and every report with which it refuses a key;
- `firmware_image`, the file an emulated machine reads in place of its firmware, or `null`;
- `rescue`, the inputs that reach the shell of rescue and the reports it prints, or `null`;
- `refusal_presence`, whether an offer states a `refusal`.
