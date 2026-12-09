pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::passphrase_source::PassphraseSource;
use crate::port::secret_encryption::SecretEncryption;
use parts::SecretSealingParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealingRequest {
    pub encrypted_file: String,
    pub recipients: Vec<String>,
}

pub struct SecretSealing<C: Composition> {
    passphrase_source: C::PassphraseSource,
    secret_encryption: C::SecretEncryption,
}

impl<C: Composition> From<SecretSealingParts<C>> for SecretSealing<C> {
    fn from(parts: SecretSealingParts<C>) -> Self {
        let SecretSealingParts {
            passphrase_source,
            secret_encryption,
        } = parts;
        Self {
            passphrase_source,
            secret_encryption,
        }
    }
}

fn sealing_error(description: &impl ToString) -> Error {
    Error::Unlock {
        description: description.to_string(),
    }
}

impl<C: Composition> SecretSealing<C> {
    pub fn try_seal(&self, request: &SealingRequest) -> Result<(), Error> {
        if request.recipients.is_empty() {
            return Err(sealing_error(
                &"a sealed passphrase names at least one recipient",
            ));
        }
        let passphrase = self
            .passphrase_source
            .try_read_new_passphrase("Passphrase: ")
            .map_err(|error| sealing_error(&error))?;
        self.secret_encryption
            .try_encrypt_secret(&passphrase, &request.recipients, &request.encrypted_file)
            .map_err(|error| sealing_error(&error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::passphrase_source::PassphraseSourceFixture;
    use crate::fixture::secret_encryption::SecretEncryptionFixture;

    fn sealing_factory() -> SecretSealing<CompositionFixture> {
        SecretSealing::from(SecretSealingParts {
            passphrase_source: PassphraseSourceFixture {
                passphrase: "typed-passphrase".to_owned(),
            },
            secret_encryption: SecretEncryptionFixture::default(),
        })
    }

    #[test]
    fn a_sealing_encrypts_the_typed_passphrase_for_every_recipient() {
        let sealing = sealing_factory();
        let request = SealingRequest {
            encrypted_file: "/home/owner/oro/passphrase.age".to_owned(),
            recipients: vec![
                "age1yubikey1first".to_owned(),
                "age1yubikey1second".to_owned(),
            ],
        };

        let outcome = sealing.try_seal(&request);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            sealing.secret_encryption.records(),
            vec![
                "typed-passphrase for age1yubikey1first age1yubikey1second \
                 into /home/owner/oro/passphrase.age"
                    .to_owned()
            ]
        );
    }

    #[test]
    fn a_sealing_without_a_recipient_writes_nothing() {
        let sealing = sealing_factory();
        let request = SealingRequest {
            encrypted_file: "/home/owner/oro/passphrase.age".to_owned(),
            recipients: Vec::new(),
        };

        let outcome = sealing.try_seal(&request);

        assert!(outcome.is_err());
        assert_eq!(sealing.secret_encryption.records(), Vec::<String>::new());
    }
}
