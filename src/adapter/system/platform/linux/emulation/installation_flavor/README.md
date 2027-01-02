# Installation flavor

`emulation.installation_flavor { machine; passphrase; firmware_image; }`: the console flavor of the
system that installs a machine in the check of a machine flake, whose one service runs the probe of
the installation. The probe reads what the machine chooses, never what it names: where the
unlocking of the machine enrolls cards, it waits for the emulated card, lets `cymenixos enroll`
derive the key of the card from the `passphrase` for the relying party and the salt of the first
card of the enrollment, with the image of the firmware of the enrollment or the `firmware_image`
the check names instead of it, and installs with that key; where the machine unlocks with a
passphrase alone, it installs with the passphrase; and where the machine encrypts nothing, it
installs without a key. It reports `probe: installer ready` and `probe: installed`, so a machine
that leaves the cards, the unlocking or both unchosen installs through the same check.

It installs with the command `cymenixos` of the generation of the machine itself, which runs as
root and needs nothing of a card or of an elevation, so the probe never takes a command that a
platform completes with the tools of an adapter.

The probe names the generation and its closure as text without a dependency, so the generation of
the installer does not contain the packages of the machine and its activation writes none of them
below `/usr/lib`. The gate that runs this flavor names both in `closure_roots`, and the installation
reads them from the image of the store. The probe joins the directory of the store and the name at
run time, since the activation writes every whole path of the store in a file as its path below
`/usr/lib`, where neither of them is.
