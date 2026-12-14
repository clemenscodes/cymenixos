# Secret decryption

The family `decryption` beside the adapters of the secrets, `age` and `sops`, which read it
from `cymenixos.tree.families."flavors/security/secrets/decryption"`. Its `program
{ token_programs; identity_file; }` is the program that opens the encrypted
files of the secrets of a machine, `secret_decryption [--start] <file>... --output <path>...`. It
tries the file of identities `identity_file`, where one is stated, and then every program of
decryption in `token_programs`, each the `decryption_program` the interface of a hardware token
states, in their order, and ends at the first that opens the files. It knows no token: everything a
token needs is its adapter's. With `--start` the machine is starting, every program receives
`--start` too, and where tokens are stated the attempt repeats every three seconds until an account
plugs in a token that answers, so a start waits for the token as it waits for the passphrase.
Without `--start` it attempts once and ends with an error where nothing opens the files.
