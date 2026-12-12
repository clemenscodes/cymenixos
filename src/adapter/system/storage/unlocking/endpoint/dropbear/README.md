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

With the `host_key_store` `trusted_platform_module`, no early file contains the key, and the private
key is on no partition in plaintext. The adapter hands the bootloader its program `endpoint-sealing`
as a measured program, which the bootloader runs with its measurement once it has written its menu,
at every boot, switch and installation, after the provisioning placed the host key: it converts the
key into the format of dropbear in a directory below `/run` it removes again, removes every index of
NV from `sealing_index` to the eighth after it, and defines one index per start the measurement
predicts, for the first eight, the start of every flavor the firmware starts itself first and then
the entries of the menu, with the attributes `ownerwrite|policyread|read_stclear` and the policy of the PCRs 4
and 9 the measurement predicts for that entry, and writes the key there. No index admits a read
through the hierarchy of the owner, so only a start that the firmware, GRUB, the kernel, its command
line and its initramfs measured as predicted reads it. Where the host key is missing, the sealing
fails, so an installation never ends with a machine that no endpoint reaches, and it never creates a
key, so a provisioned key is never replaced; without a TPM it seals nothing. The step `endpoint
session` computes the policy of the current PCRs 4 and 9 in a trial session, compares it with the
authorization policy `tpm2 nvreadpublic` states for every index, and reads only an index whose
policy matches, with its size and a policy session of the same PCRs, so no read fails and no error
of the TPM reaches the console. Once it has read the key, it locks that index against every
further read with `tpm2 nvreadlock` until the TPM starts anew, since the PCRs 4 and 9 keep their
values while the system runs, and the running system could read the key with the same policy. It runs `tpm2` of tpm2-tools, which the initramfs contains as
`/bin/tpm2` with the TCTI of tpm2-tss for `/dev/tpmrm0`, writes the key it reads as the host key of
dropbear and starts `tcpsvd`; where the machine has no TPM or no index releases a key for a start
of GRUB, whose command line names `BOOT_IMAGE`, it reports so on the console and starts no
endpoint, and the unlock waits for the console.

Where no index releases a key for a start the firmware made itself, so that the machine never
ends unreachable, the step loads efivarfs, which the
initramfs contains on demand, mounts it, writes the number of `BootCurrent` into the variable
`CymenixOSBootNext` of `platform.firmware_attempt`, prints that it restarts through GRUB and
restarts the machine at once. GRUB then finds the entry it handed to the firmware noted as an
attempt that did not start and starts the same generation itself, whose own slot releases the key,
as the README of the menu of GRUB states. A start of GRUB never restarts, so the machine restarts
once at most, and neither an unsealed key nor a key of its own reaches the endpoint.

A session hands a typed key to the unlock with `/bin/unlock`, which reads one line, without its
echo on a terminal, and writes it into the `pipe` of the unlocking, as the console does, so the
unlock opens what the first key that arrives opens. Where a step of the initramfs fails, the
session stays open and its shell is the shell of rescue beside the console.

Its step `endpoint end` ends `tcpsvd` at the completion of the initramfs, right before the switch
to the root, so no process of the initramfs keeps the port of SSH from the SSH server of the system,
and ends a dropbear only where a session is still open. A dropbear that runs as a daemon writes
`Early exit: Terminated by signal` to the log of the kernel at every such end, while `tcpsvd` ends
without an error and every dropbear of a session ends with its session. The step also flushes the
addresses of every wired interface the endpoint configured and sets it down, so the network of the
system configures that interface itself: NetworkManager otherwise assumes the address of the
initramfs as an external connection and never activates the profile the machine states.

Where the unlocking waits for a passphrase together with a card, `/bin/unlock` first prints every
line of the challenge beside the pipe, `challenge: <relying party> <salt>`, so `cymenixos unlock`
on the client answers it with the card of its person and sends `key:` and the derived keys.
