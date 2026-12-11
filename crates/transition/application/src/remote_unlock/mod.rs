pub mod digest;
pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CredentialAbsence;
use crate::port::passphrase_source::PassphraseSource;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::secret_decryption::SecretDecryption;
use parts::RemoteUnlockParts;

const KEY_PREFIX: &str = "key:";

pub struct RemoteUnlock<C: Composition> {
    remote_host: C::RemoteHost,
    card_reader: C::CardReader,
    passphrase_source: C::PassphraseSource,
    secret_decryption: C::SecretDecryption,
}

impl<C: Composition> From<RemoteUnlockParts<C>> for RemoteUnlock<C> {
    fn from(parts: RemoteUnlockParts<C>) -> Self {
        let RemoteUnlockParts {
            remote_host,
            card_reader,
            passphrase_source,
            secret_decryption,
        } = parts;
        Self {
            remote_host,
            card_reader,
            passphrase_source,
            secret_decryption,
        }
    }
}

fn unlock_error(description: &impl ToString) -> Error {
    Error::Unlock {
        description: description.to_string(),
    }
}

#[must_use]
pub fn derived_key(passphrase: &str, secret: &str) -> String {
    digest::digest_text(format!("{passphrase}\n{secret}").as_bytes())
}

fn challenges(text: &str) -> Vec<CardChallenge> {
    text.lines()
        .filter_map(|line| line.split_once(' '))
        .map(|(relying_party, salt)| CardChallenge {
            relying_party: relying_party.to_owned(),
            salt: salt.trim().to_owned(),
        })
        .collect()
}

fn try_derive_keys<K: CardReader>(
    card_reader: &K,
    passphrase: &str,
    challenges: &[CardChallenge],
    absence: CredentialAbsence,
    gathering: CardGathering,
) -> Result<Vec<String>, Error> {
    let mut keys = Vec::new();
    for challenge in challenges {
        let secrets = card_reader
            .try_read_secrets(challenge, absence, gathering)
            .map_err(|error| unlock_error(&error))?;
        keys.extend(secrets.iter().map(|secret| derived_key(passphrase, secret)));
    }
    if keys.is_empty() {
        return Err(unlock_error(&"no card answers the challenge"));
    }
    Ok(keys)
}

pub struct UnlockPorts<'ports, R, K, P> {
    pub remote_host: &'ports R,
    pub card_reader: &'ports K,
    pub passphrase_source: &'ports P,
}

pub fn try_answer_challenge<R: RemoteHost, K: CardReader, P: PassphraseSource>(
    ports: &UnlockPorts<'_, R, K, P>,
    address: &RemoteAddress,
    challenge_text: &str,
) -> Result<(), Error> {
    let stated_challenges = challenges(challenge_text);
    if stated_challenges.is_empty() {
        return Err(unlock_error(&format!("{} waits for no card", address.host)));
    }
    let prompt = format!("Passphrase for {}: ", address.host);
    let passphrase = ports
        .passphrase_source
        .try_read_passphrase(&prompt)
        .map_err(|error| unlock_error(&error))?;
    let absence = CredentialAbsence::Omission;
    let gathering = CardGathering::Race;
    let keys = try_derive_keys(
        ports.card_reader,
        &passphrase,
        &stated_challenges,
        absence,
        gathering,
    )?;
    let line = format!("{KEY_PREFIX}{}", keys.join(" "));
    ports
        .remote_host
        .try_send_unlock_line(address, &line)
        .map_err(|error| unlock_error(&error))
}

impl<C: Composition> RemoteUnlock<C> {
    pub fn try_unlock(&self, address: &RemoteAddress) -> Result<(), Error> {
        let challenge_text = self
            .remote_host
            .try_read_challenge(address)
            .map_err(|error| unlock_error(&error))?;
        let ports = UnlockPorts {
            remote_host: &self.remote_host,
            card_reader: &self.card_reader,
            passphrase_source: &self.passphrase_source,
        };
        try_answer_challenge(&ports, address, &challenge_text)
    }

    pub fn try_enroll(
        &self,
        challenge: &CardChallenge,
        encrypted_passphrase: Option<&str>,
    ) -> Result<Vec<String>, Error> {
        let passphrase = match encrypted_passphrase {
            Some(encrypted_file) => self
                .secret_decryption
                .try_decrypt_secret(encrypted_file)
                .map_err(|error| unlock_error(&error))?,
            None => self
                .passphrase_source
                .try_read_new_passphrase("Passphrase: ")
                .map_err(|error| unlock_error(&error))?,
        };
        let challenges = core::slice::from_ref(challenge);
        let absence = CredentialAbsence::Creation;
        let gathering = CardGathering::Collection;
        try_derive_keys(
            &self.card_reader,
            &passphrase,
            challenges,
            absence,
            gathering,
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::passphrase_source::PassphraseSourceFixture;
    use crate::fixture::remote_host::RemoteHostFixture;
    use crate::fixture::secret_decryption::SecretDecryptionFixture;

    const SALT: &str = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";

    fn unlock_factory(challenge: &str, secrets: &[&str]) -> RemoteUnlock<CompositionFixture> {
        let remote_host = RemoteHostFixture::default();
        remote_host.set_challenge(challenge);
        RemoteUnlock::from(RemoteUnlockParts {
            remote_host,
            card_reader: CardReaderFixture::with_secrets(secrets),
            passphrase_source: PassphraseSourceFixture {
                passphrase: "test-passphrase".to_owned(),
            },
            secret_decryption: SecretDecryptionFixture::with_secret("sealed-passphrase"),
        })
    }

    fn address_factory() -> RemoteAddress {
        RemoteAddress {
            host: "nani".to_owned(),
            port: 22,
        }
    }

    #[test]
    fn a_derived_key_is_the_digest_of_the_passphrase_a_newline_and_the_secret() {
        assert_eq!(derived_key("abc", "def"), digest::digest_text(b"abc\ndef"));
    }

    #[test]
    fn an_unlock_answers_every_card_of_the_challenge_and_sends_every_derived_key() {
        let unlock = unlock_factory(&format!("cymenixos {SALT}\n"), &["first", "second"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(()));
        let expectation = format!(
            "key:{} {}",
            derived_key("test-passphrase", "first"),
            derived_key("test-passphrase", "second")
        );
        assert_eq!(unlock.remote_host.unlock_lines(), vec![expectation]);
        let challenge = CardChallenge {
            relying_party: "cymenixos".to_owned(),
            salt: SALT.to_owned(),
        };
        assert_eq!(unlock.card_reader.challenges(), vec![challenge]);
        assert_eq!(unlock.card_reader.gatherings(), vec![CardGathering::Race]);
    }

    #[test]
    fn an_unlock_without_a_challenge_or_an_answer_sends_nothing() {
        let silent = unlock_factory("", &["first"]);
        let unanswered = unlock_factory(&format!("cymenixos {SALT}\n"), &[]);

        assert!(silent.try_unlock(&address_factory()).is_err());
        assert!(unanswered.try_unlock(&address_factory()).is_err());
        assert_eq!(silent.remote_host.unlock_lines(), Vec::<String>::new());
        assert_eq!(unanswered.remote_host.unlock_lines(), Vec::<String>::new());
    }

    #[test]
    fn an_enrollment_with_an_encrypted_passphrase_derives_from_what_the_card_decrypts() {
        let unlock = unlock_factory("", &["first", "second"]);
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: SALT.to_owned(),
        };

        let outcome = unlock.try_enroll(&challenge, Some("/nix/store/a-passphrase.age"));

        let expectation = vec![
            derived_key("sealed-passphrase", "first"),
            derived_key("sealed-passphrase", "second"),
        ];
        assert_eq!(outcome, Ok(expectation));
        assert_eq!(
            unlock.secret_decryption.files(),
            vec!["/nix/store/a-passphrase.age".to_owned()]
        );
    }

    #[test]
    fn an_enrollment_asks_every_card_and_makes_a_credential_only_where_a_card_keeps_none() {
        let unlock = unlock_factory("", &["first"]);
        let challenge = CardChallenge {
            relying_party: "cymenixos".to_owned(),
            salt: SALT.to_owned(),
        };

        let outcome = unlock.try_enroll(&challenge, None);

        assert_eq!(outcome, Ok(vec![derived_key("test-passphrase", "first")]));
        assert_eq!(
            unlock.card_reader.credentials(),
            vec!["cymenixos where absent".to_owned()]
        );
        assert_eq!(
            unlock.card_reader.gatherings(),
            vec![CardGathering::Collection]
        );
    }
}
