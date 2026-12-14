# Early programs of FIDO2

The part `early_programs` of the adapter `fido2`: `fido2-assert` of libfido2 for an image that
starts without the store, linked statically against musl through `early_program` of the platform,
built without pcsclite, with libudev-zero in place of a device manager, since the assertion names
the device of hidraw itself, and with a libcbor without link-time optimization, whose slim objects a
static link cannot read.
