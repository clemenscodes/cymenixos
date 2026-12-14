# TPM2 TSS

The adapter `tpm2_tss` of the port `flavors.(flavor).security.trusted_platform_module`: the module
through the software stack of tpm2-software, which follows the specification of the Trusted
Computing Group. The programs of the flavor reach the module through the resource manager of the
kernel, the device `/dev/tpmrm0`, which shares it among them, so no daemon runs. The adapter gives
no account and no group that device: who uses the module is a grant of the authorization of the
flavor, which the device manager realizes, and the raw device `/dev/tpm0` stays with root.

Its tools are programs of the generation: the libraries of tpm2-tss, the commands of tpm2-tools,
and the PKCS#11 module of tpm2-pkcs11, which appears as `/usr/lib/libtpm2_pkcs11.so`, with its
`tpm2_ptool`. `TPM2TOOLS_TCTI` and `TPM2_PKCS11_TCTI` of every session name the resource manager,
so no tool tries another way to the module first.

The feature API of tpm2-tss reads `/etc/tpm2-tss/fapi-config.json`, the real file of
`foreign_code/fapi-config.json`. It names the profiles in `/etc/tpm2-tss/fapi-profiles`, the real
files of the profiles of the package, the resource manager, the key store of the system in
`/var/lib/tpm2-tss/system/keystore`, the key store of every account below its home, and the
event log in `/run/tpm2-tss/eventlog`. Both directories of the system are directories of the
hierarchy that belong to root: every account reads them, which is all the feature API needs to
start, and only root writes them, such as when it provisions the module. The adapter offers its
programs, files, directories and variables as its realization in the channel `root` of the
interface `linux`.

Its interface offers the sealing and the unsealing of the port. The part `prediction` predicts
the PCRs 4 and 9 of every start, the part `sealing`, `measurement-sealing`, seals a file into the
indexes of NV from the first index it receives, one per predicted start for the first eight, with
the policy of those PCRs, and the part `verification` compares the prediction of the current start
with the PCRs of the module. The part `unsealing`, `measurement-unsealing`, runs in the initramfs
and releases the secret of the current start, and restarts a start of the firmware that the module
releases nothing for once through the bootloader. The initramfs of a consumer contains that
program, `tpm2` of tpm2-tools and the device transmission of tpm2-tss, and loads efivarfs on
demand.
