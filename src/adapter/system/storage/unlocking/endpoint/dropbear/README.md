# Dropbear

The adapter `dropbear` of the port `system.storage.unlocking.endpoint`: an early remote shell of
dropbear in the initramfs of every flavor. Before the console marker of the initramfs, so before the
unlock waits for a key, its step `endpoint network` brings every wired interface up and asks for a
lease with `udhcpc` of busybox, leaving out every wireless interface, since the key of a wireless
network would be a secret in a plaintext `/boot`, and its step `endpoint session` mounts `/dev/pts`
and starts `tcpsvd` of busybox on the `port` of its settings, which starts dropbear in the mode of
inetd for every connection, without passwords, without the forwarding of ports and agents, and
with the `authorized_keys` of its settings for root, whose shell is busybox.
The module `af_packet`, which `udhcpc` needs, loads at the start of the initramfs; the module of
the network card comes from the adapter of the model of the machine.

The host key is the file `host_key_source` of the machine, which the adapter contributes to the
bootloader as the early file `/etc/dropbear/machine_host_key`, so it never enters the store, and a
step of the transition creates with `ssh-keygen` where it is missing. It may be the host key of the
SSH server of the machine in the format of OpenSSH, such as `/etc/ssh/ssh_host_ed25519_key`, so the
machine answers with one key before and after its unlock and a client knows it once: the step
`endpoint session` converts such a key with `dropbearconvert` into
`/etc/dropbear/dropbear_ed25519_host_key`, copies a key in the format of dropbear there, and creates
a key with `dropbearkey` at every start until the early archive contains one, before `tcpsvd`
starts, so every connection of one start meets the same key.

A session hands a typed key to the unlock with `/bin/unlock`, which reads one line, without its
echo on a terminal, and writes it into the `pipe` of the unlocking, as the console does, so the
unlock opens what the first key that arrives opens. Where a step of the initramfs fails, the
session stays open and its shell is the shell of rescue beside the console.

Its step `endpoint end` ends `tcpsvd` at the completion of the initramfs, right before the switch
to the root, so no process of the initramfs keeps the port of SSH from the SSH server of the system,
and ends a dropbear only where a session is still open. A dropbear that runs as a daemon writes
`Early exit: Terminated by signal` to the log of the kernel at every such end, while `tcpsvd` ends
without an error and every dropbear of a session ends with its session.

Where the unlocking waits for a passphrase together with a card, `/bin/unlock` first prints every
line of the challenge beside the pipe, `challenge: <relying party> <salt>`, so `cymenixos unlock`
on the client answers it with the card of its person and sends `key:` and the derived keys.
