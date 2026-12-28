pub mod named_secret;
pub mod parts;
pub mod splitting_request;

use crate::Error;
use crate::composition::Composition;
use crate::passphrase_choice::try_choose_passphrase;
use crate::port::secret::encryption::SecretEncryption;
use parts::SecretSealingParts;
use splitting_request::SplittingRequest;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealingRequest {
    pub encrypted_file: String,
    pub recipients: Vec<String>,
}

pub struct SecretSealing<C: Composition> {
    passphrase_source: C::PassphraseSource,
    secret_encryption: C::SecretEncryption,
    activity_log: C::ActivityLog,
}

impl<C: Composition> From<SecretSealingParts<C>> for SecretSealing<C> {
    fn from(parts: SecretSealingParts<C>) -> Self {
        let SecretSealingParts {
            passphrase_source,
            secret_encryption,
            activity_log,
        } = parts;
        Self {
            passphrase_source,
            secret_encryption,
            activity_log,
        }
    }
}

fn name_validity(name: &str) -> bool {
    !name.is_empty()
        && name
            .split('/')
            .all(|segment| !segment.is_empty() && segment != "." && segment != "..")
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
        let passphrase = try_choose_passphrase(
            &self.passphrase_source,
            &self.activity_log,
            "Enter the passphrase you want to seal.",
        )
        .map_err(|error| sealing_error(&error))?;
        let secret = passphrase.as_bytes();
        self.secret_encryption
            .try_encrypt_secret(secret, &request.recipients, &request.encrypted_file)
            .map_err(|error| sealing_error(&error))
    }

    pub fn try_split(&self, request: &SplittingRequest) -> Result<Vec<String>, Error> {
        if request.recipients.is_empty() {
            return Err(sealing_error(
                &"a split document names at least one recipient",
            ));
        }
        let mut encrypted_files = Vec::new();
        for secret in &request.secrets {
            if !name_validity(&secret.name) {
                return Err(sealing_error(&format!(
                    "the secret {} has an empty segment, a segment . or ..",
                    secret.name
                )));
            }
            let secret_path = format!("{}/{}", request.directory, secret.name);
            let encrypted_file = self.secret_encryption.encrypted_file(&secret_path);
            let text = secret.text.as_bytes();
            self.secret_encryption
                .try_encrypt_secret(text, &request.recipients, &encrypted_file)
                .map_err(|error| sealing_error(&error))?;
            encrypted_files.push(encrypted_file);
        }
        Ok(encrypted_files)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::activity_log::ActivityLogFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::secret::encryption::SecretEncryptionFixture;
    use crate::fixture::source::passphrase::PassphraseSourceFixture;
    use named_secret::NamedSecret;

    fn sealing_factory() -> SecretSealing<CompositionFixture> {
        SecretSealing::from(SecretSealingParts {
            passphrase_source: PassphraseSourceFixture {
                passphrase: "typed-passphrase".to_owned(),
            },
            secret_encryption: SecretEncryptionFixture::default(),
            activity_log: ActivityLogFixture::default(),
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
                "typed-passphrase for age1yubikey1first age1yubikey1second into \
                 /home/owner/oro/passphrase.age"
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

    fn splitting_request(names: &[&str]) -> SplittingRequest {
        SplittingRequest {
            secrets: names
                .iter()
                .map(|name| NamedSecret {
                    name: (*name).to_owned(),
                    text: format!("value of {name}"),
                })
                .collect(),
            directory: "/home/owner/nani/secrets".to_owned(),
            recipients: vec!["age1yubikey1first".to_owned()],
        }
    }

    #[test]
    fn a_split_encrypts_every_secret_into_a_file_of_its_name() {
        let sealing = sealing_factory();
        let request = splitting_request(&["password", "mail/token"]);

        let outcome = sealing.try_split(&request);

        assert_eq!(
            outcome,
            Ok(vec![
                "/home/owner/nani/secrets/password.encrypted".to_owned(),
                "/home/owner/nani/secrets/mail/token.encrypted".to_owned(),
            ])
        );
        assert_eq!(
            sealing.secret_encryption.records(),
            vec![
                "value of password for age1yubikey1first into \
                 /home/owner/nani/secrets/password.encrypted"
                    .to_owned(),
                "value of mail/token for age1yubikey1first into \
                 /home/owner/nani/secrets/mail/token.encrypted"
                    .to_owned(),
            ]
        );
    }

    #[test]
    fn a_split_refuses_a_name_that_leaves_its_directory() {
        let sealing = sealing_factory();
        let request = splitting_request(&["../escape"]);

        let outcome = sealing.try_split(&request);

        assert!(outcome.is_err());
        assert_eq!(sealing.secret_encryption.records(), Vec::<String>::new());
    }
}
