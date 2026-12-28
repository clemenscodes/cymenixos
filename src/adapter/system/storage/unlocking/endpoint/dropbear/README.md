# Dropbear

The adapter `dropbear` of the port `system.storage.unlocking.endpoint`: an early remote shell of
dropbear in the initramfs of every flavor. It offers its realization in the channels `early`,
`root` and `boot` of the interface linux. Its early work is the work of the phase `block_device`
at the stage `opening` of the empty location `[]`, which is the storage as a whole, before any location
opens, so it runs once the device manager has settled every device and before the unlock of any
location waits for a key. Its first invocation,
the network of the endpoint, brings every wired interface up and asks for a
lease with `udhcpc` of busybox in the background, so the start never waits for it, and it retains
asking until a server answers, so a
router that comes up after the machine still gives the endpoint its address, and the end of the
endpoint stops it, leaving out every wireless interface, since the key of a wireless
network would be a secret in a plaintext `/boot`, and its second, the session of the endpoint, mounts `/dev/pts`
and starts `tcpsvd` of busybox on the `port` of its settings, which starts dropbear in the mode of
inetd for every connection, without passwords, without the forwarding of ports and agents, and
with the keys of the `account` of the port for root, whose shell is busybox: the adapter depends on
the remote shell of the flavors, `flavors.(flavor).network.remote.shell`, a map of their
interfaces, and takes the `authorized_keys` of that account from every one of them, or of every
account where the port names none; where no remote shell authorizes a key, the endpoint is an error
at `account`, since nobody could reach it.
The module `af_packet`, which `udhcpc` needs, loads at the start of the initramfs; the module of
the network card comes from the adapter of the model of the machine.

The host key is the file `host_key_source` of the machine, `/var/lib/dropbear/initramfs_host_key`
where the port names none, which the adapter offers in the channel `boot` as the early file `/etc/dropbear/machine_host_key`, so it never enters the store, and a
invocation of the phase `transition` of the activation creates with `ssh-keygen` where it is missing. It may be the host key of the
SSH server of the machine in the format of OpenSSH, such as `/etc/ssh/ssh_host_ed25519_key`, so the
machine answers with one key before and after its unlock and a client knows it once: the session
of the endpoint converts such a key with `dropbearconvert` into
`/etc/dropbear/dropbear_ed25519_host_key`, copies a key in the format of dropbear there, and creates
a key with `dropbearkey` at every start until the early archive contains one, before `tcpsvd`
starts, so every connection of one start meets the same key.

With the `host_key_store` `trusted_platform_module`, no early file contains the key, and the private
key is on no partition in plaintext. The adapter depends on the trusted platform module of the
flavors, `flavors.(flavor).security.trusted_platform_module`, a map of their interfaces, and reads
its interface alone, so it knows no tool of the module; a store in the module without a flavor that
states one is an error at `host_key_store`. It offers the bootloader a measured program in the
channel `boot`: its
`sealing`, the program `endpoint-sealing`, which the bootloader runs with the program of its starts
once it has written its menu, at every boot, switch and installation, after the provisioning written
the host key, and the `verification` of the sealing of the module. The sealing converts the key
into the format of dropbear in a directory below `/run` it removes again and hands that file and
its `sealing_index` to the `program` of the sealing of the module, which seals it to every start
of the bootloader. Where the host key is missing, the sealing fails, so an installation never ends
with a machine that no endpoint reaches, and it never creates a key, so a provisioned key is never
replaced.

The initramfs contains the `contents` of the unsealing of the module and its `modules` on demand.
The session of the endpoint hands the `program` of the unsealing its `sealing_index` and
`/etc/dropbear/dropbear_ed25519_host_key`, and starts `tcpsvd` once that program released the key;
where it releases none, the session reports so on the console and starts no endpoint, and the unlock
waits for the console.

A session hands a typed key to the unlock with `/bin/unlock`, which reads one line, without its
echo on a terminal, and writes it into the `pipe` of the unlocking, as the console does, so the
endpoint knows no path of the unlocking itself, and an unlocking that states no pipe is an error.
The unlock opens what the first key that arrives opens. Where an invocation of the initramfs fails, the
session stays open and its shell is the shell of rescue beside the console.

Its invocation of the phase `completion` ends `tcpsvd` at the completion of the initramfs, right before the switch
to the root, so no process of the initramfs retains the port of SSH from the SSH server of the system,
and ends a dropbear only where a session is still open. A dropbear that runs as a daemon writes
`Early exit: Terminated by signal` to the log of the kernel at every such end, while `tcpsvd` ends
without an error and every dropbear of a session ends with its session. The network stays up, so
the machine stays reachable while the activation runs and its rescue shell answers at once where
the activation fails. The endpoint never takes an address away: NetworkManager starts with
`retain-configuration=no` and activates the profile the machine states on the interface the
initramfs raised, instead of assuming its address as an external connection.

Where the unlocking waits for a passphrase together with a card, `/bin/unlock` first prints every
line of the challenge beside the pipe, `challenge: <relying party> <salt>`, so `cymenixos unlock`
on the client answers it with the card of the owner and sends `key:` and the derived keys. The
client also reads every key of a file of secrets the initramfs contains as sealed for the cards,
below `/etc/cymenixos/sealings`, unseals it with the card of the owner and sends it in the same
line, so the system that starts opens its secrets without a card of its own.

Where the port retains the host key in the TPM, the adapter seals it into the indexes of NV from its
setting `sealing_index` on, 0x13C0000 by default in the range of the owner.

It offers in the channel `probes` of the interface `linux` the probe `endpoint_host_key`, the
program `endpoint-host-key-probe`, which finds the host key of the endpoint at its source, owned by
root, readable by root alone and containing a private key.

In the channel root it also offers the phase `rescue`, which the rescue shell of the activation
runs before its shell: it raises the network as the endpoint raised it in the initramfs, a fixed
address where a wired connection states one and DHCP otherwise, writes the authorized keys of the
endpoint to `/etc/rescue/authorized_keys`, below no directory that every account may write, as
dropbear demands, converts the host key of `host_key_source` for dropbear,
or creates one where that key is missing, and starts dropbear on the port of the endpoint with
logins by key alone. Where the activation fails before the accounts exist, it writes a
`/etc/passwd` with root alone and a `/etc/shells` with its shell, so the owner reaches the rescue
shell from the network, and it leaves both files of a root that has them as they are, whose
shells name the hierarchy and never the store.
