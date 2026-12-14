pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CredentialAbsence;
use crate::port::secret::decryption::SecretDecryption;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use parts::CardAccessParts;

pub struct CardAccess<C: Composition> {
    card_reader: C::CardReader,
    secret_decryption: C::SecretDecryption,
}

impl<C: Composition> From<CardAccessParts<C>> for CardAccess<C> {
    fn from(parts: CardAccessParts<C>) -> Self {
        let CardAccessParts {
            card_reader,
            secret_decryption,
        } = parts;
        Self {
            card_reader,
            secret_decryption,
        }
    }
}

fn card_error(description: &impl ToString) -> Error {
    Error::Card {
        description: description.to_string(),
    }
}

impl<C: Composition> CardAccess<C> {
    pub fn try_make_credential(&self, relying_party: &str) -> Result<(), Error> {
        self.card_reader
            .try_make_credential(relying_party)
            .map_err(|error| card_error(&error))
    }

    pub fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    ) -> Result<Vec<String>, Error> {
        self.card_reader
            .try_read_secrets(challenge, absence, gathering)
            .map_err(|error| card_error(&error))
    }

    pub fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<Vec<u8>, Error> {
        self.secret_decryption
            .try_decrypt_secret(encrypted_file)
            .map_err(|error| card_error(&error))
    }

    pub fn try_decrypt_secrets(&self, encrypted_files: &[String]) -> Result<Vec<Vec<u8>>, Error> {
        self.secret_decryption
            .try_decrypt_secrets(encrypted_files)
            .map_err(|error| card_error(&error))
    }

    pub fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Error> {
        self.secret_decryption
            .try_read_card_recipients()
            .map_err(|error| card_error(&error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::secret::decryption::SecretDecryptionFixture;

    fn access_factory(secrets: &[&str]) -> CardAccess<CompositionFixture> {
        CardAccess::from(CardAccessParts {
            card_reader: CardReaderFixture::with_secrets(secrets),
            secret_decryption: SecretDecryptionFixture::with_secret("sealed-passphrase"),
        })
    }

    #[test]
    fn a_request_for_secrets_reads_every_plugged_card_for_the_challenge() {
        let access = access_factory(&["first", "second"]);
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: "AAEC".to_owned(),
        };
        let absence = CredentialAbsence::Omission;
        let gathering = CardGathering::Collection;

        let secrets = access.try_read_secrets(&challenge, absence, gathering);

        assert_eq!(secrets, Ok(vec!["first".to_owned(), "second".to_owned()]));
    }

    #[test]
    fn a_request_for_a_credential_makes_it_for_the_relying_party() {
        let access = access_factory(&[]);

        let outcome = access.try_make_credential("oro");

        assert_eq!(outcome, Ok(()));
        assert_eq!(access.card_reader.credentials(), vec!["oro".to_owned()]);
    }

    #[test]
    fn a_request_for_a_decryption_yields_the_secret_of_the_file() {
        let access = access_factory(&[]);

        let secret = access.try_decrypt_secret("passphrase.age");

        assert_eq!(secret, Ok(b"sealed-passphrase".to_vec()));
    }

    #[test]
    fn a_request_for_decryptions_yields_the_secret_of_every_file_in_its_order() {
        let access = access_factory(&[]);
        let encrypted_files = ["first.age".to_owned(), "second.age".to_owned()];

        let secrets = access.try_decrypt_secrets(&encrypted_files);

        assert_eq!(
            secrets,
            Ok(vec![
                b"sealed-passphrase".to_vec(),
                b"sealed-passphrase".to_vec()
            ])
        );
        assert_eq!(access.secret_decryption.files(), encrypted_files.to_vec());
    }

    #[test]
    fn a_place_without_a_card_names_no_recipient_and_no_error() {
        let access = access_factory(&[]);

        let card_recipients = access.try_read_card_recipients();

        assert_eq!(card_recipients, Ok(Vec::new()));
    }
}
