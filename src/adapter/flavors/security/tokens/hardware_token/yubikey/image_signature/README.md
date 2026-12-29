# Image signature

`yubikey_image_signature --key <uri> [--certificate <file>]... [--] <file>...` signs programs of EFI with
Authenticode, with the key of a YubiKey through `osslsigncode` and the PKCS#11 provider of OpenSSL. The key is a
URI of PKCS#11, such as `pkcs11:id=%02;type=private`, the slot 9c.

`--certificate` names the certificates whose cards may sign. A card is asked only if its certificate in that slot
is one of them, so a card with another key never receives a PIN. Without the option every card with a certificate in
the slot may sign.

`card_windows` decides which machine asks for which card. A card is looked for through `libykcs11.so` here and
through the PKCS#11 socket that a machine forwards to `p11-kit-remote/<machine>`, and its window opens through the agent of the
account at that machine. A machine whose agent or forwarded socket does not answer is asked nothing.

The scdaemon of an agent hides a card it uses from PKCS#11, at the start or at any time later. So the program compares
the cards of the agent with the visible ones and asks for `SCD KILLSCD` where a card is hidden, unless it is known to
have another key.

## The update of a key of Secure Boot

`--variable <name> --time <time>` signs an EFI signature list instead of a program, such as the one of `PK`, and
replaces the file with the signed update that `platform_update` of the enrollment expects. The time, such as
`2026-01-01 00:00:00`, is a part of the signature. The platform key is in the slot 9d, `pkcs11:id=%03;type=private`.

It needs no root: the program runs as the account whose agent shows the window, or as root for that account.

## PIN and touch

`token_login` first proves the PIN at the card with the serial. A wrong PIN costs one try there and never reaches
the signature. It is asked again at the same card, with the number of tries that remain for a card here. A forwarded card
only tells when one try is left. The provider then reads the PIN from an inherited descriptor, never from a file.

A key with the touch policy `always` wants one touch for every file, so the window says how many come. A missed
touch is asked again without the PIN. A signature that fails sooner than a touch can time out is an error. The files
change only once every one of them is signed and its signature proven against the certificate of the card.
