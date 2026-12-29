pub mod card_seal;
pub mod parts;
pub mod resealing_request;
pub mod sealing_challenge;
pub mod sealing_secret;

use crate::Error;
use crate::card::decryption::CardDecryption;
use crate::card::race::CardRace;
use crate::card::roll::card_fingerprint;
use crate::composition::Composition;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CredentialAbsence;
use crate::port::card_reader::secret_pair::SecretPair;
use crate::port::program_runner::ProgramRunner;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use crate::port::secret::decryption::decryption_request::DecryptionRequest;
use crate::port::secret::decryption::recipient_need::RecipientNeed;
use crate::port::secret::encryption::SecretEncryption;
use crate::port::secret::encryption::recipient_coverage::RecipientCoverage;
use crate::remote_unlock::derived_key;
use card_seal::CardSeal;
use parts::CardAccessParts;
use resealing_request::ResealingRequest;
use sealing_challenge::SealingChallenge;
use sealing_secret::SealingSecret;

pub const SEALING_SALT: &str = "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8=";

pub struct CardAccess<C: Composition> {
    card_race: CardRace<C>,
    program_runner: C::ProgramRunner,
    card_decryption: CardDecryption<C>,
    secret_encryption: C::SecretEncryption,
}

impl<C: Composition> From<CardAccessParts<C>> for CardAccess<C> {
    fn from(parts: CardAccessParts<C>) -> Self {
        let CardAccessParts {
            card_race,
            program_runner,
            card_decryption,
            secret_encryption,
        } = parts;
        Self {
            card_race,
            program_runner,
            card_decryption,
            secret_encryption,
        }
    }
}

fn card_error(description: &impl ToString) -> Error {
    Error::Card {
        description: description.to_string(),
    }
}

#[must_use]
pub fn answered_need(card_recipients: &[CardRecipient]) -> RecipientNeed {
    if card_recipients.is_empty() {
        RecipientNeed::Open
    } else {
        RecipientNeed::Satisfied
    }
}

fn reseal_candidates(card_recipients: &[CardRecipient], request: &ResealingRequest) -> Vec<String> {
    let mut candidates: Vec<String> = card_recipients
        .iter()
        .map(|card_recipient| card_recipient.recipient.clone())
        .collect();
    candidates.extend(request.recipients.iter().cloned());
    candidates
}

fn reseal_recipients(coverage: &RecipientCoverage, request: &ResealingRequest) -> Vec<String> {
    let mut recipients = coverage.recipients.clone();
    for recipient in &request.recipients {
        if !recipients.contains(recipient) {
            recipients.push(recipient.clone());
        }
    }
    recipients
}

impl<C: Composition> CardAccess<C> {
    pub fn try_make_credential(&self, relying_party: &str) -> Result<(), Error> {
        self.card_race
            .try_make_credential(relying_party)
            .map_err(|error| card_error(&error))
    }

    pub fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    ) -> Result<Vec<String>, Error> {
        self.card_race
            .try_read_secrets(challenge, absence, gathering, &[])
            .map_err(|error| card_error(&error))
    }

    pub fn try_decrypt_secrets(&self, request: &DecryptionRequest) -> Result<Vec<Vec<u8>>, Error> {
        self.card_decryption
            .try_decrypt_secrets(request)
            .map_err(|error| card_error(&error))
    }

    pub fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Error> {
        self.card_decryption
            .try_read_card_recipients(&answered_need)
            .map_err(|error| card_error(&error))
    }

    fn try_read_sealing_secrets(
        &self,
        challenge: &SealingChallenge,
    ) -> Result<Vec<SealingSecret>, Error> {
        let relying_party = challenge.relying_party.clone();
        let gathering = CardGathering::Collection { card_count: 0 };
        let absence = CredentialAbsence::Omission;
        let Some(salt) = challenge.maybe_salt.clone() else {
            let sealing_challenge = CardChallenge {
                relying_party,
                salt: SEALING_SALT.to_owned(),
            };
            let secrets = self.try_read_secrets(&sealing_challenge, absence, gathering)?;
            return Ok(secrets
                .into_iter()
                .map(|secret| SealingSecret {
                    maybe_fingerprint: None,
                    secret,
                })
                .collect());
        };
        let factor_challenge = CardChallenge {
            relying_party,
            salt,
        };
        let pairs = self
            .card_race
            .try_read_secret_pairs(&factor_challenge, SEALING_SALT, absence, gathering, &[])
            .map_err(|error| card_error(&error))?;
        Ok(pairs
            .into_iter()
            .map(|pair| {
                let SecretPair {
                    secret,
                    sealing_secret,
                } = pair;
                SealingSecret {
                    maybe_fingerprint: Some(card_fingerprint(&secret)),
                    secret: sealing_secret,
                }
            })
            .collect())
    }

    pub fn try_read_card_seals(
        &self,
        challenge: &SealingChallenge,
    ) -> Result<Vec<CardSeal>, Error> {
        let maybe_firmware_digest = challenge
            .maybe_firmware
            .as_ref()
            .map(|image| image.try_measure(&self.program_runner))
            .transpose()?;
        let secret = &challenge.passphrase;
        let decryption = secret.decryption().text();
        let arguments = secret.decryption_arguments();
        let content = self
            .program_runner
            .try_read_program_output(decryption, &arguments)
            .map_err(|error| card_error(&error))?;
        let passphrase = String::from_utf8(content).map_err(|error| card_error(&error))?;
        let sealing_secrets = self.try_read_sealing_secrets(challenge)?;
        if sealing_secrets.is_empty() {
            return Err(card_error(&"no card answers the challenge of the sealing"));
        }
        let mut seals = Vec::new();
        for sealing_secret in sealing_secrets {
            let SealingSecret {
                maybe_fingerprint,
                secret,
            } = sealing_secret;
            let sealing_key = derived_key(&passphrase, &secret, maybe_firmware_digest.as_deref());
            let recipient = self
                .secret_encryption
                .try_derive_recipient(&sealing_key)
                .map_err(|error| card_error(&error))?;
            seals.push(CardSeal {
                maybe_fingerprint,
                recipient,
            });
        }
        Ok(seals)
    }

    pub fn try_derive_identity(&self, sealing_key: &str) -> Result<String, Error> {
        self.secret_encryption
            .try_derive_identity(sealing_key)
            .map_err(|error| card_error(&error))
    }

    pub fn try_reseal(&self, request: &ResealingRequest) -> Result<Vec<String>, Error> {
        if request.recipients.is_empty() {
            return Err(card_error(&"a reseal names at least one recipient"));
        }
        let need = |card_recipients: &[CardRecipient]| {
            let candidates = reseal_candidates(card_recipients, request);
            let coverage_need = request.encrypted_files.iter().all(|encrypted_file| {
                self.secret_encryption
                    .try_read_recipient_coverage(encrypted_file, &candidates)
                    .map_or(true, |coverage| coverage.losses.is_empty())
            });
            if coverage_need {
                RecipientNeed::Satisfied
            } else {
                RecipientNeed::Open
            }
        };
        let card_recipients = self
            .card_decryption
            .try_read_card_recipients(&need)
            .map_err(|error| card_error(&error))?;
        let candidates = reseal_candidates(&card_recipients, request);
        let mut coverages = Vec::new();
        let mut losses = Vec::new();
        for encrypted_file in &request.encrypted_files {
            let coverage = self
                .secret_encryption
                .try_read_recipient_coverage(encrypted_file, &candidates)
                .map_err(|error| card_error(&error))?;
            losses.extend(coverage.losses.iter().cloned());
            coverages.push(coverage);
        }
        if !losses.is_empty() {
            let description = format!("the reseal loses {}; no file changed", losses.join(", "));
            return Err(card_error(&description));
        }
        let file_count = request.encrypted_files.len();
        let decryption_request = DecryptionRequest {
            purpose: Some(format!("the reseal of {file_count} files")),
            encrypted_files: request.encrypted_files.clone(),
        };
        let secrets = self.try_decrypt_secrets(&decryption_request)?;
        let mut notes = Vec::new();
        for ((encrypted_file, secret), coverage) in
            request.encrypted_files.iter().zip(secrets).zip(coverages)
        {
            let recipients = reseal_recipients(&coverage, request);
            self.secret_encryption
                .try_encrypt_secret(&secret, &recipients, encrypted_file)
                .map_err(|error| card_error(&error))?;
            let recipient_count = recipients.len();
            notes.push(format!(
                "{encrypted_file} resealed for {recipient_count} recipients"
            ));
        }
        Ok(notes)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::card::decryption::decryption_reach::DecryptionReach;
    use crate::firmware_image::FirmwareImage;
    use crate::fixture::card_decryption::card_decryption_factory;
    use crate::fixture::card_race::card_race_factory;
    use crate::fixture::card_reader::CardReaderFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::program_runner::ProgramRunnerFixture;
    use crate::fixture::remote_host::FIRMWARE_DIGEST;
    use crate::fixture::secret::decryption::SecretDecryptionFixture;
    use crate::fixture::secret::encryption::SecretEncryptionFixture;
    use crate::port::card_reader::card_reach::CardReach;
    use crate::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
    use crate::storage::declaration::enrollment::passphrase_secret::parts::PassphraseSecretParts;
    use crate::storage::declaration::tool::Tool;

    const DECRYPTION: &str = "/nix/store/a-secrets/bin/card_decryption";

    fn decryption_runner() -> ProgramRunnerFixture {
        let program_runner = ProgramRunnerFixture::default();
        program_runner.insert_output(DECRYPTION, b"typed-passphrase");
        program_runner
    }

    fn access_factory(secrets: &[&str]) -> CardAccess<CompositionFixture> {
        CardAccess::from(CardAccessParts {
            card_race: card_race_factory(
                CardReach::Everywhere,
                CardReaderFixture::with_secrets(secrets),
            ),
            program_runner: decryption_runner(),
            card_decryption: card_decryption_factory(
                DecryptionReach::Race,
                SecretDecryptionFixture::with_secret("sealed-passphrase"),
            ),
            secret_encryption: SecretEncryptionFixture::default(),
        })
    }

    fn card_recipients() -> Vec<CardRecipient> {
        vec![
            CardRecipient {
                serial: "15580510".to_owned(),
                recipient: "age1yubikey1matcha".to_owned(),
            },
            CardRecipient {
                serial: "17204853".to_owned(),
                recipient: "age1yubikey1sequwitie".to_owned(),
            },
        ]
    }

    fn resealing_factory(file_recipients: &[&str]) -> CardAccess<CompositionFixture> {
        let recipients = card_recipients();
        CardAccess::from(CardAccessParts {
            card_race: card_race_factory(CardReach::Everywhere, CardReaderFixture::default()),
            program_runner: ProgramRunnerFixture::default(),
            card_decryption: card_decryption_factory(
                DecryptionReach::Race,
                SecretDecryptionFixture::with_card_recipients("machine-key", &recipients),
            ),
            secret_encryption: SecretEncryptionFixture::with_file_recipients(file_recipients),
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
        let gathering = CardGathering::Collection { card_count: 0 };

        let secrets = access.try_read_secrets(&challenge, absence, gathering);

        assert_eq!(secrets, Ok(vec!["first".to_owned(), "second".to_owned()]));
    }

    #[test]
    fn a_request_for_a_credential_makes_it_for_the_relying_party() {
        let access = access_factory(&[]);

        let outcome = access.try_make_credential("oro");

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            access.card_race.card_reader().credentials(),
            vec!["oro".to_owned()]
        );
    }

    #[test]
    fn a_request_for_decryptions_yields_the_secret_of_every_file_in_its_order() {
        let access = access_factory(&[]);
        let encrypted_files = vec!["first.age".to_owned(), "second.age".to_owned()];
        let request = DecryptionRequest {
            purpose: Some("the passphrase of the disks of oro".to_owned()),
            encrypted_files: encrypted_files.clone(),
        };

        let secrets = access.try_decrypt_secrets(&request);

        assert_eq!(
            secrets,
            Ok(vec![
                b"sealed-passphrase".to_vec(),
                b"sealed-passphrase".to_vec()
            ])
        );
        assert_eq!(
            access.card_decryption.secret_decryption().files(),
            encrypted_files
        );
    }

    #[test]
    fn a_request_for_decryptions_hands_its_purpose_to_the_cards_once() {
        let access = access_factory(&[]);
        let request = DecryptionRequest {
            purpose: Some("the passphrase of the disks of oro".to_owned()),
            encrypted_files: vec!["first.age".to_owned(), "second.age".to_owned()],
        };

        let secrets = access.try_decrypt_secrets(&request);

        assert!(secrets.is_ok());
        assert_eq!(
            access.card_decryption.secret_decryption().purposes(),
            vec![Some("the passphrase of the disks of oro".to_owned())]
        );
    }

    #[test]
    fn a_location_without_a_card_names_no_recipient_and_no_error() {
        let access = access_factory(&[]);

        let card_recipients = access.try_read_card_recipients();

        assert_eq!(card_recipients, Ok(Vec::new()));
    }

    fn sealing_challenge(maybe_salt: Option<&str>) -> SealingChallenge {
        SealingChallenge {
            relying_party: "nani".to_owned(),
            passphrase: PassphraseSecret::from(PassphraseSecretParts {
                source: "/home/owner/nani/passphrase.age".to_owned(),
                name: "unlocking/passphrase".to_owned(),
                decryption: Tool::from(DECRYPTION),
            }),
            maybe_salt: maybe_salt.map(str::to_owned),
            maybe_firmware: None,
        }
    }

    #[test]
    fn a_sealing_decrypts_the_passphrase_through_the_declared_decryption_and_types_nothing() {
        let access = access_factory(&["first"]);
        let challenge = sealing_challenge(Some("factor-salt"));

        let seals = access.try_read_card_seals(&challenge);

        assert!(seals.is_ok());
        assert_eq!(
            access.program_runner.programs(),
            vec![format!(
                "{DECRYPTION} /home/owner/nani/passphrase.age unlocking/passphrase"
            )]
        );
    }

    #[test]
    fn a_sealing_reads_both_secrets_of_every_card_in_one_collection() {
        let access = access_factory(&["first", "second"]);
        let challenge = sealing_challenge(Some("factor-salt"));

        let seals = access.try_read_card_seals(&challenge);

        assert!(seals.is_ok());
        let factor_challenge = CardChallenge {
            relying_party: "nani".to_owned(),
            salt: "factor-salt".to_owned(),
        };
        assert_eq!(
            access.card_race.card_reader().challenges(),
            vec![factor_challenge]
        );
        assert_eq!(
            access.card_race.card_reader().sealing_salts(),
            vec![SEALING_SALT.to_owned()]
        );
        assert_eq!(
            access.card_race.card_reader().gatherings(),
            vec![CardGathering::Collection { card_count: 0 }]
        );
    }

    #[test]
    fn a_seal_derives_its_recipient_from_the_passphrase_and_the_sealing_secret_as_the_start_does() {
        let access = access_factory(&["first"]);
        let challenge = sealing_challenge(Some("factor-salt"));

        let seals = access.try_read_card_seals(&challenge);

        let sealing_key = derived_key("typed-passphrase", "first sealing", None);
        let seal = CardSeal {
            maybe_fingerprint: Some(card_fingerprint("first")),
            recipient: format!("recipient of {sealing_key}"),
        };
        assert_eq!(seals, Ok(vec![seal]));
    }

    #[test]
    fn a_seal_of_a_machine_with_the_factor_of_its_firmware_mixes_in_its_digest() {
        let access = access_factory(&["first"]);
        let digest_output = FIRMWARE_DIGEST.as_bytes();
        access.program_runner.insert_output("sh", digest_output);
        let challenge = SealingChallenge {
            maybe_firmware: Some(FirmwareImage {
                path: "/home/owner/image.rom".to_owned(),
                measurement: Tool::from("/nix/store/a-firmware-measurement"),
            }),
            ..sealing_challenge(Some("factor-salt"))
        };

        let seals = access.try_read_card_seals(&challenge);

        let sealing_key = derived_key("typed-passphrase", "first sealing", Some(FIRMWARE_DIGEST));
        let seal = CardSeal {
            maybe_fingerprint: Some(card_fingerprint("first")),
            recipient: format!("recipient of {sealing_key}"),
        };
        assert_eq!(seals, Ok(vec![seal]));
    }

    #[test]
    fn a_sealing_without_the_salt_of_the_factor_asks_the_sealing_salt_alone() {
        let access = access_factory(&["first"]);
        let challenge = sealing_challenge(None);

        let seals = access.try_read_card_seals(&challenge);

        let sealing_key = derived_key("typed-passphrase", "first", None);
        let seal = CardSeal {
            maybe_fingerprint: None,
            recipient: format!("recipient of {sealing_key}"),
        };
        assert_eq!(seals, Ok(vec![seal]));
        let sealing_challenge = CardChallenge {
            relying_party: "nani".to_owned(),
            salt: SEALING_SALT.to_owned(),
        };
        assert_eq!(
            access.card_race.card_reader().challenges(),
            vec![sealing_challenge]
        );
    }

    #[test]
    fn a_sealing_that_no_card_answers_is_an_error() {
        let access = access_factory(&[]);
        let challenge = sealing_challenge(Some("factor-salt"));

        let seals = access.try_read_card_seals(&challenge);

        assert!(seals.is_err());
    }

    #[test]
    fn an_identity_derives_from_the_sealing_key() {
        let access = access_factory(&[]);

        let identity = access.try_derive_identity("ab01");

        assert_eq!(identity, Ok("identity of ab01".to_owned()));
    }

    fn resealing_request(encrypted_files: &[&str]) -> ResealingRequest {
        ResealingRequest {
            encrypted_files: encrypted_files.iter().copied().map(str::to_owned).collect(),
            recipients: vec!["age1matcha".to_owned(), "age1sequwitie".to_owned()],
        }
    }

    #[test]
    fn a_reseal_retains_the_cards_of_a_file_and_adds_the_requested_recipients() {
        let access = resealing_factory(&["age1yubikey1matcha", "age1yubikey1sequwitie"]);
        let request = resealing_request(&["password.age"]);

        let notes = access.try_reseal(&request);

        assert_eq!(
            notes,
            Ok(vec!["password.age resealed for 4 recipients".to_owned()])
        );
        assert_eq!(
            access.secret_encryption.records(),
            vec![
                "machine-key for age1yubikey1matcha age1yubikey1sequwitie age1matcha \
                 age1sequwitie into password.age"
                    .to_owned()
            ]
        );
    }

    #[test]
    fn a_reseal_adds_no_card_that_the_file_does_not_name() {
        let access = resealing_factory(&["age1yubikey1matcha"]);
        let request = resealing_request(&["password.age"]);

        let notes = access.try_reseal(&request);

        assert!(notes.is_ok());
        assert_eq!(
            access.secret_encryption.records(),
            vec![
                "machine-key for age1yubikey1matcha age1matcha age1sequwitie into password.age"
                    .to_owned()
            ]
        );
    }

    #[test]
    fn a_reseal_names_a_requested_recipient_that_the_file_already_names_once() {
        let access = resealing_factory(&["age1yubikey1matcha", "age1matcha"]);
        let request = resealing_request(&["password.age"]);

        let notes = access.try_reseal(&request);

        assert!(notes.is_ok());
        assert_eq!(
            access.secret_encryption.records(),
            vec![
                "machine-key for age1yubikey1matcha age1matcha age1sequwitie into password.age"
                    .to_owned()
            ]
        );
    }

    #[test]
    fn a_reseal_stops_reading_cards_once_the_cards_of_its_files_answered() {
        let access = resealing_factory(&["age1yubikey1matcha"]);
        let request = resealing_request(&["password.age"]);

        let notes = access.try_reseal(&request);

        assert!(notes.is_ok());
        let delivered: Vec<String> = access
            .card_decryption
            .secret_decryption()
            .delivered_recipients()
            .into_iter()
            .map(|card_recipient| card_recipient.recipient)
            .collect();
        assert_eq!(delivered, vec!["age1yubikey1matcha".to_owned()]);
    }

    #[test]
    fn a_request_for_recipients_ends_with_the_first_card_that_answers() {
        let access = resealing_factory(&[]);

        let card_recipients = access.try_read_card_recipients();

        let recipients: Result<Vec<String>, Error> = card_recipients.map(|card_recipients| {
            card_recipients
                .into_iter()
                .map(|card_recipient| card_recipient.recipient)
                .collect()
        });
        assert_eq!(recipients, Ok(vec!["age1yubikey1matcha".to_owned()]));
    }

    #[test]
    fn a_reseal_decrypts_every_file_in_one_request() {
        let access = resealing_factory(&["age1yubikey1matcha"]);
        let request = resealing_request(&["password.age", "host_key.age"]);

        let notes = access.try_reseal(&request);

        assert!(notes.is_ok());
        assert_eq!(
            access.card_decryption.secret_decryption().purposes(),
            vec![Some("the reseal of 2 files".to_owned())]
        );
    }

    #[test]
    fn a_reseal_that_would_lose_a_recipient_changes_no_file_and_decrypts_nothing() {
        let access = resealing_factory(&["age1yubikey1matcha", "age1yubikey1stranger"]);
        let request = resealing_request(&["password.age", "host_key.age"]);

        let notes = access.try_reseal(&request);

        let description = "the reseal loses age1yubikey1stranger of password.age, \
                           age1yubikey1stranger of host_key.age; no file changed"
            .to_owned();
        assert_eq!(notes, Err(Error::Card { description }));
        assert_eq!(access.secret_encryption.records(), Vec::<String>::new());
        assert_eq!(
            access.card_decryption.secret_decryption().files(),
            Vec::<String>::new()
        );
    }

    #[test]
    fn a_reseal_without_a_recipient_changes_no_file() {
        let access = resealing_factory(&["age1yubikey1matcha"]);
        let request = ResealingRequest {
            encrypted_files: vec!["password.age".to_owned()],
            recipients: Vec::new(),
        };

        let notes = access.try_reseal(&request);

        assert!(notes.is_err());
        assert_eq!(access.secret_encryption.records(), Vec::<String>::new());
    }
}
