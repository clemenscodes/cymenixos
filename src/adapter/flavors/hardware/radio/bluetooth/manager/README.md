# Manager

The port `flavors.(flavor).hardware.radio.bluetooth.manager`: the programs that pair, connect and
configure the bluetooth devices of a flavor through its bluetooth daemon, each with the mechanism
it runs on the machine. Its node selects a list of adapters, side by side, since one manager never
retains another from the daemon, such as blueman beside the manager of a desktop. The daemon itself
is the business of the port `flavors.(flavor).hardware.radio.bluetooth`, whose adapter knows no
manager.
