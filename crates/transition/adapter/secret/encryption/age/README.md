# Age

The adapter `age` of the port `SecretEncryption` of `transition_application`: a secret, such as
the passphrase the owner types once for the disks of a machine, encrypted by `age --encrypt --armor`
from its standard input for every recipient it receives, such as the keys of age in the slots of
PIV of the cards of the owner, `age1yubikey1...`, into the file it names, which a file of the
machine repository then is, so `cymenixos deploy` decrypts it with any one of those cards. The
encryption needs no card, since a recipient is a public key. It names the encrypted file of a
secret path by adding `.age`, so a split of secrets writes `<directory>/<name>.age`.
