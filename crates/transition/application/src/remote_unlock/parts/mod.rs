use crate::composition::Composition;

pub struct RemoteUnlockParts<C: Composition> {
    pub remote_host: C::RemoteHost,
    pub card_reader: C::CardReader,
    pub passphrase_source: C::PassphraseSource,
    pub secret_decryption: C::SecretDecryption,
    pub program_runner: C::ProgramRunner,
}
