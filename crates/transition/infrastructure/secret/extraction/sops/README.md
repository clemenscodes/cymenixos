# Sops

The adapter `sops` of the port `SecretExtraction` of `transition_application`: one value of a
document of sops, opened with the key of that document, the 32 bytes the cards of the owner seal
in its metadata `sops.age`, which `cymenixos card decryption` unseals. The document is the JSON
form of the file of sops, whose keys retain their order, since the digest of sops follows it.

It walks the document as sops does: every value below a key that ends in the
`unencrypted_suffix` is plain, and where the metadata states an `encrypted_suffix`, only a value
below a key that ends in it is sealed. A sealed value, `ENC[AES256_GCM,data:...,iv:...,tag:...]`,
opens with AES-256 in the mode GCM, its nonce of 32 bytes and the path of its keys, each followed
by a colon, as its additional data, so a value moved to another key opens nothing. The digest
SHA-512 of every value, of the sealed ones alone where `mac_only_encrypted` is set, in their
order, must be the value `sops.mac`, which opens with the text of `lastmodified` as its additional
data, so a value that was changed, added or removed fails the whole document. A document that
names a regular expression of sops, which decides which values are sealed, is refused.

The name of the value is the path of its keys joined by `/`, such as `mail/token`, and only a
value that is no map and no list is a secret. A test opens a document that sops 3.13.3 sealed.
