pub mod digest;
pub mod parts;

use std::collections::BTreeMap;

use crate::Error;
use crate::card::roll::CardCoverage;
use crate::card::roll::try_call_roll;
use crate::composition::Composition;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CredentialAbsence;
use crate::port::program_runner::ProgramRunner;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::secret::decryption::SecretDecryption;
use crate::port::source::passphrase::PassphraseSource;
use parts::RemoteUnlockParts;
use transition_core_storage_declaration::enrollment::passphrase_secret::PassphraseSecret;

const KEY_PREFIX: &str = "key:";
const SEALED_PREFIX: &str = "sealed:";

pub struct RemoteUnlock<C: Composition> {
    remote_host: C::RemoteHost,
    card_reader: C::CardReader,
    passphrase_source: C::PassphraseSource,
    secret_decryption: C::SecretDecryption,
    program_runner: C::ProgramRunner,
}

impl<C: Composition> From<RemoteUnlockParts<C>> for RemoteUnlock<C> {
    fn from(parts: RemoteUnlockParts<C>) -> Self {
        let RemoteUnlockParts {
            remote_host,
            card_reader,
            passphrase_source,
            secret_decryption,
            program_runner,
        } = parts;
        Self {
            remote_host,
            card_reader,
            passphrase_source,
            secret_decryption,
            program_runner,
        }
    }
}

fn unlock_error(description: &impl ToString) -> Error {
    Error::Unlock {
        description: description.to_string(),
    }
}

#[must_use]
pub fn derived_key(passphrase: &str, secret: &str, maybe_firmware_digest: Option<&str>) -> String {
    let text = match maybe_firmware_digest {
        Some(firmware_digest) => format!("{passphrase}\n{secret}\n{firmware_digest}"),
        None => format!("{passphrase}\n{secret}"),
    };
    digest::digest_text(text.as_bytes())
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
        keys.extend(
            secrets
                .iter()
                .map(|secret| derived_key(passphrase, secret, None)),
        );
    }
    if keys.is_empty() {
        return Err(unlock_error(&"no card answers the challenge"));
    }
    Ok(keys)
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnrollmentOutcome {
    pub keys: Vec<String>,
    pub notes: Vec<String>,
}

pub struct UnlockPorts<'ports, R, K, P, S> {
    pub remote_host: &'ports R,
    pub card_reader: &'ports K,
    pub passphrase_source: &'ports P,
    pub secret_decryption: &'ports S,
}

#[must_use]
pub fn hexadecimal_text(bytes: &[u8]) -> String {
    let mut text = String::new();
    for byte in bytes {
        let pair = format!("{byte:02X}");
        text.push_str(&pair);
    }
    text
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SealedKeys {
    pub tokens: Vec<String>,
    pub notes: Vec<String>,
}

fn unsealed_keys<R: RemoteHost, S: SecretDecryption>(
    remote_host: &R,
    secret_decryption: &S,
    address: &RemoteAddress,
) -> SealedKeys {
    let host = &address.host;
    let note = |error: &dyn ToString| {
        format!(
            "the sealed keys of {host} stay sealed, so its start asks a card for them: {}",
            error.to_string()
        )
    };
    let sealings = match remote_host.try_read_sealings(address) {
        Ok(sealings) => sealings,
        Err(error) => {
            return SealedKeys {
                tokens: Vec::new(),
                notes: vec![note(&error)],
            };
        }
    };
    if sealings.is_empty() {
        return SealedKeys::default();
    }
    let documents: Vec<String> = sealings
        .iter()
        .map(|sealing| sealing.document.clone())
        .collect();
    match secret_decryption.try_decrypt_secrets(&documents) {
        Ok(keys) => SealedKeys {
            tokens: sealings
                .iter()
                .zip(keys)
                .map(|(sealing, key)| format!("{}:{}", sealing.name, hexadecimal_text(&key)))
                .collect(),
            notes: Vec::new(),
        },
        Err(error) => SealedKeys {
            tokens: Vec::new(),
            notes: vec![note(&error)],
        },
    }
}

fn try_read_unlock_line<K: CardReader, P: PassphraseSource>(
    card_reader: &K,
    passphrase_source: &P,
    host: &str,
    challenge_text: &str,
) -> Result<String, Error> {
    let stated_challenges = challenges(challenge_text);
    let prompt = format!("Passphrase for {host}: ");
    let passphrase = passphrase_source
        .try_read_passphrase(&prompt)
        .map_err(|error| unlock_error(&error))?;
    if stated_challenges.is_empty() {
        return Ok(passphrase);
    }
    let absence = CredentialAbsence::Omission;
    let gathering = CardGathering::Race;
    let keys = try_derive_keys(
        card_reader,
        &passphrase,
        &stated_challenges,
        absence,
        gathering,
    )?;
    Ok(format!("{KEY_PREFIX}{}", keys.join(" ")))
}

pub fn try_answer_challenge<
    R: RemoteHost,
    K: CardReader,
    P: PassphraseSource,
    S: SecretDecryption,
>(
    ports: &UnlockPorts<'_, R, K, P, S>,
    address: &RemoteAddress,
    challenge_text: &str,
) -> Result<Vec<String>, Error> {
    let line = try_read_unlock_line(
        ports.card_reader,
        ports.passphrase_source,
        &address.host,
        challenge_text,
    )?;
    let sealed_keys = unsealed_keys(ports.remote_host, ports.secret_decryption, address);
    if !sealed_keys.tokens.is_empty() {
        let sealed_line = format!("{SEALED_PREFIX}{}", sealed_keys.tokens.join(" "));
        ports
            .remote_host
            .try_send_unlock_line(address, &sealed_line)
            .map_err(|error| unlock_error(&error))?;
    }
    ports
        .remote_host
        .try_send_unlock_line(address, &line)
        .map_err(|error| unlock_error(&error))?;
    Ok(sealed_keys.notes)
}

impl<C: Composition> RemoteUnlock<C> {
    pub fn try_unlock(&self, address: &RemoteAddress) -> Result<Vec<String>, Error> {
        let challenge_text = self
            .remote_host
            .try_read_challenge(address)
            .map_err(|error| unlock_error(&error))?;
        let ports = UnlockPorts {
            remote_host: &self.remote_host,
            card_reader: &self.card_reader,
            passphrase_source: &self.passphrase_source,
            secret_decryption: &self.secret_decryption,
        };
        try_answer_challenge(&ports, address, &challenge_text)
    }

    pub fn try_enroll(
        &self,
        challenge: &CardChallenge,
        passphrase: Option<&PassphraseSecret>,
        card_fingerprints: &BTreeMap<String, String>,
        coverage: CardCoverage,
        maybe_firmware_digest: Option<&str>,
    ) -> Result<EnrollmentOutcome, Error> {
        let passphrase = match passphrase {
            Some(secret) => {
                let content = self
                    .program_runner
                    .try_read_program_output(
                        secret.decryption().text(),
                        &secret.decryption_arguments(),
                    )
                    .map_err(|error| unlock_error(&error))?;
                String::from_utf8(content).map_err(|error| unlock_error(&error))?
            }
            None => self
                .passphrase_source
                .try_read_new_passphrase("Passphrase: ")
                .map_err(|error| unlock_error(&error))?,
        };
        let secrets = self
            .card_reader
            .try_read_secrets(
                challenge,
                CredentialAbsence::Creation,
                CardGathering::Collection,
            )
            .map_err(|error| unlock_error(&error))?;
        let notes = try_call_roll(card_fingerprints, &secrets, coverage)?;
        if secrets.is_empty() {
            return Err(unlock_error(&"no card answers the challenge"));
        }
        let keys = secrets
            .iter()
            .map(|secret| derived_key(&passphrase, secret, maybe_firmware_digest))
            .collect();
        Ok(EnrollmentOutcome { keys, notes })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::card::roll::card_fingerprint;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::program_runner::ProgramRunnerFixture;
    use crate::fixture::remote_host::RemoteHostFixture;
    use crate::fixture::secret::decryption::SecretDecryptionFixture;
    use crate::fixture::source::passphrase::PassphraseSourceFixture;
    use crate::port::remote_host::Sealing;
    use transition_core_storage_declaration::enrollment::passphrase_secret::parts::PassphraseSecretParts;
    use transition_core_storage_declaration::tool::Tool;

    const SALT: &str = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";

    const DECRYPTION: &str = "/nix/store/a-secrets/bin/card_decryption";

    fn decryption_runner() -> ProgramRunnerFixture {
        let program_runner = ProgramRunnerFixture::default();
        program_runner.insert_output(DECRYPTION, b"sealed-passphrase");
        program_runner
    }

    fn passphrase_secret() -> PassphraseSecret {
        PassphraseSecret::from(PassphraseSecretParts {
            source: "/nix/store/a-passphrase.age".to_owned(),
            name: "unlocking/passphrase".to_owned(),
            decryption: Tool::from(DECRYPTION),
        })
    }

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
            program_runner: decryption_runner(),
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
        assert_eq!(
            derived_key("abc", "def", None),
            digest::digest_text(b"abc\ndef")
        );
    }

    #[test]
    fn a_derived_key_with_the_firmware_appends_a_newline_and_its_digest() {
        assert_eq!(
            derived_key("abc", "def", Some("0123")),
            digest::digest_text(b"abc\ndef\n0123")
        );
    }

    #[test]
    fn an_unlock_sends_the_key_of_every_sealing_on_a_line_of_its_own_before_the_keys() {
        let unlock = unlock_factory(&format!("cymenixos {SALT}\n"), &["first"]);
        let sealing = Sealing {
            name: "secrets".to_owned(),
            document: "/run/user/1000/cymenixos/sealings/secrets".to_owned(),
        };
        unlock.remote_host.set_sealings(&[sealing]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(Vec::new()));
        let key_text = hexadecimal_text(b"sealed-passphrase");
        let key_line = format!("key:{}", derived_key("test-passphrase", "first", None));
        assert_eq!(
            unlock.remote_host.unlock_lines(),
            vec![format!("sealed:secrets:{key_text}"), key_line]
        );
        assert_eq!(
            unlock.secret_decryption.files(),
            vec!["/run/user/1000/cymenixos/sealings/secrets".to_owned()]
        );
    }

    #[test]
    fn an_unlock_whose_sealings_no_card_opens_still_sends_the_keys_and_names_it() {
        let remote_host = RemoteHostFixture::default();
        remote_host.set_challenge(&format!("cymenixos {SALT}\n"));
        let sealing = Sealing {
            name: "secrets".to_owned(),
            document: "secrets.json".to_owned(),
        };
        remote_host.set_sealings(&[sealing]);
        let unlock: RemoteUnlock<CompositionFixture> = RemoteUnlock::from(RemoteUnlockParts {
            remote_host,
            card_reader: CardReaderFixture::with_secrets(&["first"]),
            passphrase_source: PassphraseSourceFixture {
                passphrase: "test-passphrase".to_owned(),
            },
            secret_decryption: SecretDecryptionFixture::with_refusal(),
            program_runner: decryption_runner(),
        });

        let outcome = unlock.try_unlock(&address_factory());

        let notes = outcome.unwrap_or_default();
        assert_eq!(notes.len(), 1);
        let key_line = format!("key:{}", derived_key("test-passphrase", "first", None));
        assert_eq!(unlock.remote_host.unlock_lines(), vec![key_line]);
    }

    #[test]
    fn an_unlock_answers_every_card_of_the_challenge_and_sends_every_derived_key() {
        let unlock = unlock_factory(&format!("cymenixos {SALT}\n"), &["first", "second"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(Vec::new()));
        let expectation = format!(
            "key:{} {}",
            derived_key("test-passphrase", "first", None),
            derived_key("test-passphrase", "second", None)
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
    fn an_unlock_without_a_challenge_sends_the_passphrase_alone() {
        let unlock = unlock_factory("", &["first"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(Vec::new()));
        assert_eq!(
            unlock.remote_host.unlock_lines(),
            vec!["test-passphrase".to_owned()]
        );
        assert_eq!(unlock.card_reader.challenges(), Vec::new());
    }

    #[test]
    fn an_unlock_whose_challenge_no_card_answers_sends_nothing() {
        let unanswered = unlock_factory(&format!("cymenixos {SALT}\n"), &[]);

        assert!(unanswered.try_unlock(&address_factory()).is_err());
        assert_eq!(unanswered.remote_host.unlock_lines(), Vec::<String>::new());
    }

    #[test]
    fn an_enrollment_with_an_encrypted_passphrase_derives_from_what_the_card_decrypts() {
        let unlock = unlock_factory("", &["first", "second"]);
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: SALT.to_owned(),
        };

        let outcome = unlock.try_enroll(
            &challenge,
            Some(&passphrase_secret()),
            &BTreeMap::new(),
            CardCoverage::Every,
            None,
        );

        let keys = vec![
            derived_key("sealed-passphrase", "first", None),
            derived_key("sealed-passphrase", "second", None),
        ];
        assert_eq!(outcome.map(|enrollment| enrollment.keys), Ok(keys));
        assert_eq!(
            unlock.program_runner.programs(),
            vec![format!(
                "{DECRYPTION} /nix/store/a-passphrase.age unlocking/passphrase"
            )]
        );
    }

    #[test]
    fn an_enrollment_asks_every_card_and_makes_a_credential_only_where_a_card_keeps_none() {
        let unlock = unlock_factory("", &["first"]);
        let challenge = CardChallenge {
            relying_party: "cymenixos".to_owned(),
            salt: SALT.to_owned(),
        };

        let outcome = unlock.try_enroll(
            &challenge,
            None,
            &BTreeMap::new(),
            CardCoverage::Every,
            None,
        );

        let keys = vec![derived_key("test-passphrase", "first", None)];
        assert_eq!(outcome.map(|enrollment| enrollment.keys), Ok(keys));
        assert_eq!(
            unlock.card_reader.credentials(),
            vec!["cymenixos where absent".to_owned()]
        );
        assert_eq!(
            unlock.card_reader.gatherings(),
            vec![CardGathering::Collection]
        );
    }

    #[test]
    fn an_enrollment_with_named_cards_fails_where_a_named_card_does_not_answer() {
        let unlock = unlock_factory("", &["first"]);
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: SALT.to_owned(),
        };
        let card_fingerprints = BTreeMap::from([
            ("matcha".to_owned(), card_fingerprint("first")),
            ("sequwitie".to_owned(), card_fingerprint("absent")),
        ]);

        let every = unlock.try_enroll(
            &challenge,
            None,
            &card_fingerprints,
            CardCoverage::Every,
            None,
        );
        let partial = unlock.try_enroll(
            &challenge,
            None,
            &card_fingerprints,
            CardCoverage::Partial,
            None,
        );

        assert!(every.is_err());
        let notes = vec![
            "the card matcha answered".to_owned(),
            "the named cards sequwitie did not answer and stay without a key".to_owned(),
        ];
        assert_eq!(partial.map(|enrollment| enrollment.notes), Ok(notes));
    }
}
