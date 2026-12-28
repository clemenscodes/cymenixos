# Resolution

The port `flavors.(flavor).network.names.resolution`, an `Option`: which nameservers the machine
asks. Its setting `nameservers` states the nameservers of the flavor itself, and its interface
names its `record`, the programs through which a network or a tunnel hands it nameservers of its
own as a record:

- `record.addition` takes the name of the source, such as the name of a network interface, as
  its only argument and the addresses of its nameservers on its standard input, one per line, and
  retains them as the record of that source, instead of an earlier one;
- `record.removal` takes the name of the source as its only argument and removes its record, and
  a source without a record is no error.

A consumer relies on these programs alone and never on the adapter that provides them. A tool that
hands its nameservers to a resolution through a command line of its own reaches the program of its
platform through a channel of that platform, such as `name_resolution` of the interface `linux`.
