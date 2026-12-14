# Digest list

The signature list of EFI of the SHA-256 `digests` the enrollment receives, `digests.esl`: for every
digest one list of the type of SHA-256 with one entry, the identifier of its `owner` in the byte
order of EFI followed by the digest, so `db` admits a file of exactly that content.
