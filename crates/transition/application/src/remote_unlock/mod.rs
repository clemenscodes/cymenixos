pub mod card_keys;
pub mod digest;
pub mod parts;
pub mod stated_challenge;

use std::collections::BTreeMap;

use crate::Error;
use crate::card::race::CardRace;
use crate::card::roll::CardCoverage;
use crate::card::roll::card_fingerprint;
use crate::card::roll::try_call_roll;
use crate::composition::Composition;
use crate::firmware_image::FirmwareImage;
use crate::passphrase_choice::try_choose_passphrase;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CredentialAbsence;
use crate::port::card_reader::secret_pair::SecretPair;
use crate::port::program_runner::ProgramRunner;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::source::passphrase::PassphraseSource;
use crate::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
use crate::window_heading::WindowHeading;
use crate::window_heading::set_window_heading;
use card_keys::CardKeys;
use parts::RemoteUnlockParts;
use stated_challenge::StatedChallenge;

const KEY_PREFIX: &str = "key:";
const SEALED_PREFIX: &str = "sealed:";

pub struct RemoteUnlock<C: Composition> {
    remote_host: C::RemoteHost,
    card_race: CardRace<C>,
    passphrase_source: C::PassphraseSource,
    program_runner: C::ProgramRunner,
    activity_log: C::ActivityLog,
}

impl<C: Composition> From<RemoteUnlockParts<C>> for RemoteUnlock<C> {
    fn from(parts: RemoteUnlockParts<C>) -> Self {
        let RemoteUnlockParts {
            remote_host,
            card_race,
            passphrase_source,
            program_runner,
            activity_log,
        } = parts;
        Self {
            remote_host,
            card_race,
            passphrase_source,
            program_runner,
            activity_log,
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

fn challenges(text: &str) -> Vec<StatedChallenge> {
    text.lines()
        .filter_map(StatedChallenge::maybe_from_line)
        .collect()
}

#[must_use]
pub fn sealing_word(
    passphrase: &str,
    pair: &SecretPair,
    maybe_firmware_digest: Option<&str>,
) -> String {
    let SecretPair {
        secret,
        sealing_secret,
    } = pair;
    let fingerprint = card_fingerprint(secret);
    let sealing_key = derived_key(passphrase, sealing_secret, maybe_firmware_digest);
    format!("{fingerprint}:{sealing_key}")
}

fn try_derive_keys<C: Composition>(
    card_race: &CardRace<C>,
    passphrase: &str,
    challenges: &[StatedChallenge],
    gathering: CardGathering,
) -> Result<CardKeys, Error> {
    let mut card_keys = CardKeys::default();
    for stated in challenges {
        let challenge = &stated.challenge;
        let maybe_firmware_digest = stated.maybe_firmware_digest.as_deref();
        if maybe_firmware_digest == Some("") {
            return Err(unlock_error(&"the machine cannot measure its firmware"));
        }
        if let Some(sealing_salt) = &stated.maybe_sealing_salt {
            let absence = CredentialAbsence::Omission;
            let pairs = card_race
                .try_read_secret_pairs(challenge, sealing_salt, absence, gathering, &[])
                .map_err(|error| unlock_error(&error))?;
            for pair in &pairs {
                let key = derived_key(passphrase, &pair.secret, maybe_firmware_digest);
                let word = sealing_word(passphrase, pair, maybe_firmware_digest);
                card_keys.keys.push(key);
                card_keys.sealing_words.push(word);
            }
        } else {
            let absence = CredentialAbsence::Omission;
            let secrets = card_race
                .try_read_secrets(challenge, absence, gathering, &[])
                .map_err(|error| unlock_error(&error))?;
            card_keys.keys.extend(
                secrets
                    .iter()
                    .map(|secret| derived_key(passphrase, secret, maybe_firmware_digest)),
            );
        }
    }
    if card_keys.keys.is_empty() {
        return Err(unlock_error(&"no card answers the challenge"));
    }
    Ok(card_keys)
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnrollmentOutcome {
    pub keys: Vec<String>,
    pub notes: Vec<String>,
}

pub struct UnlockPorts<'ports, C: Composition> {
    pub remote_host: &'ports C::RemoteHost,
    pub card_race: &'ports CardRace<C>,
    pub passphrase_source: &'ports C::PassphraseSource,
}

fn try_read_unlock_lines<C: Composition>(
    ports: &UnlockPorts<'_, C>,
    host: &str,
    challenge_text: &str,
) -> Result<Vec<String>, Error> {
    let stated_challenges = challenges(challenge_text);
    let prompt = format!(
        "Enter the disk passphrase of {host}.\n\nAfter that, a second window asks you to touch a \
         card."
    );
    let passphrase = ports
        .passphrase_source
        .try_read_passphrase(&prompt)
        .map_err(|error| unlock_error(&error))?;
    unlock_lines(ports.card_race, &passphrase, &stated_challenges)
}

fn unlock_lines<C: Composition>(
    card_race: &CardRace<C>,
    passphrase: &str,
    stated_challenges: &[StatedChallenge],
) -> Result<Vec<String>, Error> {
    let passphrase = passphrase.to_owned();
    if stated_challenges.is_empty() {
        return Ok(vec![passphrase]);
    }
    let gathering = CardGathering::Race;
    let card_keys = try_derive_keys(card_race, &passphrase, stated_challenges, gathering)?;
    let mut lines = Vec::new();
    if !card_keys.sealing_words.is_empty() {
        lines.push(format!(
            "{SEALED_PREFIX}{}",
            card_keys.sealing_words.join(" ")
        ));
    }
    lines.push(format!("{KEY_PREFIX}{}", card_keys.keys.join(" ")));
    Ok(lines)
}

pub fn try_answer_challenge<C: Composition>(
    ports: &UnlockPorts<'_, C>,
    address: &RemoteAddress,
    challenge_text: &str,
) -> Result<(), Error> {
    let lines = try_read_unlock_lines(ports, &address.host, challenge_text)?;
    for line in &lines {
        ports
            .remote_host
            .try_send_unlock_line(address, line)
            .map_err(|error| unlock_error(&error))?;
    }
    Ok(())
}

impl<C: Composition> RemoteUnlock<C> {
    pub fn try_unlock(&self, address: &RemoteAddress) -> Result<(), Error> {
        let challenge_text = self
            .remote_host
            .try_read_challenge(address)
            .map_err(|error| unlock_error(&error))?;
        let ports = UnlockPorts {
            remote_host: &self.remote_host,
            card_race: &self.card_race,
            passphrase_source: &self.passphrase_source,
        };
        set_window_heading(&WindowHeading {
            text: format!("Unlock of {}", address.host),
            step: 0,
        });
        try_answer_challenge(&ports, address, &challenge_text)
    }

    pub fn try_enroll(
        &self,
        challenge: &CardChallenge,
        passphrase: Option<&PassphraseSecret>,
        card_fingerprints: &BTreeMap<String, String>,
        coverage: CardCoverage,
        maybe_firmware: Option<&FirmwareImage>,
    ) -> Result<EnrollmentOutcome, Error> {
        let maybe_firmware_digest = maybe_firmware
            .map(|image| image.try_measure(&self.program_runner))
            .transpose()?;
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
            None => try_choose_passphrase(
                &self.passphrase_source,
                &self.activity_log,
                "Enter the new disk passphrase.",
            )
            .map_err(|error| unlock_error(&error))?,
        };
        let secrets = self
            .card_race
            .try_read_secrets(
                challenge,
                CredentialAbsence::Creation,
                CardGathering::Collection {
                    card_count: card_fingerprints.len(),
                },
                &[],
            )
            .map_err(|error| unlock_error(&error))?;
        let notes = try_call_roll(card_fingerprints, &secrets, coverage)?;
        if secrets.is_empty() {
            return Err(unlock_error(&"no card answers the challenge"));
        }
        let keys = secrets
            .iter()
            .map(|secret| derived_key(&passphrase, secret, maybe_firmware_digest.as_deref()))
            .collect();
        Ok(EnrollmentOutcome { keys, notes })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::activity_log::ActivityLogFixture;
    use crate::fixture::card_race::card_race_factory;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::program_runner::ProgramRunnerFixture;
    use crate::fixture::remote_host::RemoteHostFixture;
    use crate::fixture::source::passphrase::PassphraseSourceFixture;
    use crate::port::card_reader::card_reach::CardReach;
    use crate::storage::declaration::enrollment::passphrase_secret::parts::PassphraseSecretParts;
    use crate::storage::declaration::tool::Tool;

    const SALT: &str = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=";

    const SEALING_SALT: &str = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=";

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
            card_race: card_race_factory(
                CardReach::Everywhere,
                CardReaderFixture::with_secrets(secrets),
            ),
            passphrase_source: PassphraseSourceFixture {
                passphrase: "test-passphrase".to_owned(),
            },
            program_runner: decryption_runner(),
            activity_log: ActivityLogFixture::default(),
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
    fn an_unlock_with_a_sealing_asks_every_card_once_and_sends_its_sealing_keys_before_its_keys() {
        let unlock = unlock_factory(
            &format!("cymenixos {SALT} {SEALING_SALT}\n"),
            &["first", "second"],
        );

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(()));
        let word = |secret: &str| {
            format!(
                "{}:{}",
                card_fingerprint(secret),
                derived_key("test-passphrase", &format!("{secret} sealing"), None)
            )
        };
        let sealed_line = format!("sealed:{} {}", word("first"), word("second"));
        let key_line = format!(
            "key:{} {}",
            derived_key("test-passphrase", "first", None),
            derived_key("test-passphrase", "second", None)
        );
        assert_eq!(
            unlock.remote_host.unlock_lines(),
            vec![sealed_line, key_line]
        );
        assert_eq!(
            unlock.card_race.card_reader().sealing_salts(),
            vec![SEALING_SALT.to_owned()]
        );
        assert_eq!(
            unlock.card_race.card_reader().gatherings(),
            vec![CardGathering::Race]
        );
    }

    #[test]
    fn an_unlock_mixes_the_digest_of_the_challenge_into_the_key_and_the_sealing_key() {
        let challenge = format!("nani {SALT} {SEALING_SALT} firmware:0123\n");
        let unlock = unlock_factory(&challenge, &["first"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(()));
        let fingerprint = card_fingerprint("first");
        let sealing_key = derived_key("test-passphrase", "first sealing", Some("0123"));
        let key = derived_key("test-passphrase", "first", Some("0123"));
        assert_eq!(
            unlock.remote_host.unlock_lines(),
            vec![
                format!("sealed:{fingerprint}:{sealing_key}"),
                format!("key:{key}")
            ]
        );
    }

    #[test]
    fn an_unlock_of_a_machine_that_cannot_measure_its_firmware_asks_no_card() {
        let challenge = format!("nani {SALT} {SEALING_SALT} firmware:\n");
        let unlock = unlock_factory(&challenge, &["first"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert!(outcome.is_err());
        assert_eq!(unlock.card_race.card_reader().challenges(), Vec::new());
    }

    #[test]
    fn an_unlock_answers_every_card_of_the_challenge_and_sends_every_derived_key() {
        let unlock = unlock_factory(&format!("cymenixos {SALT}\n"), &["first", "second"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(()));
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
        assert_eq!(unlock.card_race.card_reader().challenges(), vec![challenge]);
        assert_eq!(
            unlock.card_race.card_reader().gatherings(),
            vec![CardGathering::Race]
        );
    }

    #[test]
    fn an_unlock_without_a_challenge_sends_the_passphrase_alone() {
        let unlock = unlock_factory("", &["first"]);

        let outcome = unlock.try_unlock(&address_factory());

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            unlock.remote_host.unlock_lines(),
            vec!["test-passphrase".to_owned()]
        );
        assert_eq!(unlock.card_race.card_reader().challenges(), Vec::new());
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
    fn an_enrollment_asks_every_card_and_makes_a_credential_only_where_a_card_retains_none() {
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
            unlock.card_race.card_reader().credentials(),
            vec!["cymenixos where absent".to_owned()]
        );
        assert_eq!(
            unlock.card_race.card_reader().gatherings(),
            vec![CardGathering::Collection { card_count: 0 }]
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
