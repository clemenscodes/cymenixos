pub mod digest;
pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardReader;
use crate::port::passphrase_source::PassphraseSource;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use parts::RemoteUnlockParts;

const KEY_PREFIX: &str = "key:";

pub struct RemoteUnlock<C: Composition> {
    remote_host: C::RemoteHost,
    card_reader: C::CardReader,
    passphrase_source: C::PassphraseSource,
}

impl<C: Composition> From<RemoteUnlockParts<C>> for RemoteUnlock<C> {
    fn from(parts: RemoteUnlockParts<C>) -> Self {
        let RemoteUnlockParts {
            remote_host,
            card_reader,
            passphrase_source,
        } = parts;
        Self {
            remote_host,
            card_reader,
            passphrase_source,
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

impl<C: Composition> RemoteUnlock<C> {
    fn try_derive_keys(
        &self,
        passphrase: &str,
        challenges: &[CardChallenge],
    ) -> Result<Vec<String>, Error> {
        let mut keys = Vec::new();
        for challenge in challenges {
            let secrets = self
                .card_reader
                .try_read_secrets(challenge)
                .map_err(|error| unlock_error(&error))?;
            keys.extend(secrets.iter().map(|secret| derived_key(passphrase, secret)));
        }
        if keys.is_empty() {
            return Err(unlock_error(&"no card answers the challenge"));
        }
        Ok(keys)
    }

    pub fn try_unlock(&self, address: &RemoteAddress) -> Result<(), Error> {
        let challenge_text = self
            .remote_host
            .try_read_challenge(address)
            .map_err(|error| unlock_error(&error))?;
        let stated_challenges = challenges(&challenge_text);
        if stated_challenges.is_empty() {
            return Err(unlock_error(&format!("{} waits for no card", address.host)));
        }
        let prompt = format!("Passphrase for {}: ", address.host);
        let passphrase = self
            .passphrase_source
            .try_read_passphrase(&prompt)
            .map_err(|error| unlock_error(&error))?;
        let keys = self.try_derive_keys(&passphrase, &stated_challenges)?;
        let line = format!("{KEY_PREFIX}{}", keys.join(" "));
        self.remote_host
            .try_send_unlock_line(address, &line)
            .map_err(|error| unlock_error(&error))
    }

    pub fn try_enroll(&self, challenge: &CardChallenge) -> Result<String, Error> {
        self.card_reader
            .try_make_credential(&challenge.relying_party)
            .map_err(|error| unlock_error(&error))?;
        let passphrase = self
            .passphrase_source
            .try_read_passphrase("Passphrase: ")
            .map_err(|error| unlock_error(&error))?;
        let repetition = self
            .passphrase_source
            .try_read_passphrase("Passphrase again: ")
            .map_err(|error| unlock_error(&error))?;
        if passphrase != repetition {
            return Err(unlock_error(&"the passphrases differ"));
        }
        let keys = self.try_derive_keys(&passphrase, core::slice::from_ref(challenge))?;
        keys.into_iter()
            .next()
            .ok_or_else(|| unlock_error(&"no card answers the challenge"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::passphrase_source::PassphraseSourceFixture;
    use crate::fixture::remote_host::RemoteHostFixture;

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
    fn an_enrollment_makes_a_credential_and_yields_the_derived_key() {
        let unlock = unlock_factory("", &["first"]);
        let challenge = CardChallenge {
            relying_party: "cymenixos".to_owned(),
            salt: SALT.to_owned(),
        };

        let outcome = unlock.try_enroll(&challenge);

        assert_eq!(outcome, Ok(derived_key("test-passphrase", "first")));
        assert_eq!(
            unlock.card_reader.credentials(),
            vec!["cymenixos".to_owned()]
        );
    }
}
