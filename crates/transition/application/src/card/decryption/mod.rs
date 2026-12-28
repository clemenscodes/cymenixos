pub mod decision;
pub mod decryption_reach;
pub mod error;
pub mod parts;
pub mod window_text;

use core::fmt;
use core::time::Duration;

use crate::card::race_decision::RaceDecision;
use crate::composition::Composition;
use crate::port::activity_log::ActivityLog;
use crate::port::card_notice::CardNotice;
use crate::port::clock::Clock;
use crate::port::secret::decryption::SecretDecryption;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use crate::port::secret::decryption::decryption_request::DecryptionRequest;
use crate::port::secret::decryption::decryption_subject::DecryptionSubject;
use crate::port::secret::decryption::location_recipients::LocationRecipients;
use crate::port::secret::decryption::pin_answer::PinAnswer;
use crate::port::secret::decryption::pin_tries::PinTries;
use crate::port::secret::decryption::plaintext_answer::PlaintextAnswer;
use crate::port::secret::decryption::plaintext_outcome::PlaintextOutcome;
use crate::port::secret::decryption::recipient_need::RecipientNeed;
use crate::port::secret::decryption::session_outcome::SessionOutcome;
use crate::port::secret::decryption::token_location::TokenLocation;
use crate::port::secret::decryption::token_recipients::TokenRecipients;
use crate::port::secret::decryption::token_session::TokenSession;
use crate::port::source::passphrase::PassphraseSource;
use decision::gathered_recipients;
use decision::maybe_winner;
use decision::plaintext_decision;
use decryption_reach::DecryptionReach;
use error::CardDecryptionError;
use error::reader_error;
use parts::CardDecryptionParts;
use window_text::card_lines;
use window_text::decryption_line;
use window_text::key_absence_line;
use window_text::key_request_line;
use window_text::location_names;
use window_text::pin_prompt;
use window_text::purpose_text;
use window_text::race_line;
use window_text::readable_subject;
use window_text::touch_notice_text;

const CARD_PAUSE: Duration = Duration::from_secs(1);
const TOUCH_RETRIES: u32 = 3;

type Session<C> = <<C as Composition>::SecretDecryption as SecretDecryption>::Session;

pub struct CardDecryption<C: Composition> {
    reach: DecryptionReach,
    secret_decryption: C::SecretDecryption,
    passphrase_source: C::PassphraseSource,
    card_notice: C::CardNotice,
    clock: C::Clock,
    activity_log: C::ActivityLog,
}

impl<C: Composition> From<CardDecryptionParts<C>> for CardDecryption<C> {
    fn from(parts: CardDecryptionParts<C>) -> Self {
        let CardDecryptionParts {
            reach,
            secret_decryption,
            passphrase_source,
            card_notice,
            clock,
            activity_log,
        } = parts;
        Self {
            reach,
            secret_decryption,
            passphrase_source,
            card_notice,
            clock,
            activity_log,
        }
    }
}

fn need_decision(need: RecipientNeed) -> RaceDecision {
    match need {
        RecipientNeed::Satisfied => RaceDecision::Closed,
        RecipientNeed::Open => RaceDecision::Open,
    }
}

impl<C: Composition> CardDecryption<C> {
    #[cfg(test)]
    pub(crate) const fn secret_decryption(&self) -> &C::SecretDecryption {
        &self.secret_decryption
    }

    pub fn try_decrypt_secrets(
        &self,
        request: &DecryptionRequest,
    ) -> Result<Vec<Vec<u8>>, CardDecryptionError> {
        let purpose = purpose_text(request);
        let encrypted_files = &request.encrypted_files;
        let subject = DecryptionSubject {
            purpose: &purpose,
            encrypted_files,
        };
        let plaintexts = match &self.reach {
            DecryptionReach::Race => self.try_race(&subject)?,
            DecryptionReach::Location { location } => {
                self.secret_decryption.watch_input();
                self.try_decrypt_here(location, &subject)?
            }
            DecryptionReach::Identity { identity_file } => self
                .secret_decryption
                .try_decrypt_with_identity(identity_file, encrypted_files)
                .map_err(|error| reader_error(&error))?,
        };
        if plaintexts.len() != encrypted_files.len() {
            return Err(CardDecryptionError::PlaintextCount {
                plaintext_count: plaintexts.len(),
                file_count: encrypted_files.len(),
                purpose,
            });
        }
        Ok(plaintexts)
    }

    pub fn try_read_card_recipients(
        &self,
        need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
    ) -> Result<Vec<CardRecipient>, CardDecryptionError> {
        match &self.reach {
            DecryptionReach::Race => self.try_gather_recipients(need),
            DecryptionReach::Location { location } => {
                self.secret_decryption.watch_input();
                self.try_read_location_recipients(location)
            }
            DecryptionReach::Identity { identity_file } => self
                .secret_decryption
                .try_read_identity_recipients(identity_file)
                .map_err(|error| reader_error(&error)),
        }
    }

    fn try_read_location_recipients(
        &self,
        location: &TokenLocation,
    ) -> Result<Vec<CardRecipient>, CardDecryptionError> {
        let tokens = self
            .try_await_session(location)?
            .try_read_token_recipients()
            .map_err(|error| reader_error(&error))?;
        let mut card_recipients = Vec::new();
        for TokenRecipients { serial, recipients } in tokens {
            if recipients.is_empty() {
                self.note(&key_absence_line(location, &serial));
            }
            card_recipients.extend(recipients.into_iter().map(|recipient| CardRecipient {
                serial: serial.clone(),
                recipient,
            }));
        }
        Ok(card_recipients)
    }

    fn note(&self, line: &impl fmt::Display) {
        self.activity_log.record(&line.to_string());
    }

    fn try_race(
        &self,
        subject: &DecryptionSubject<'_>,
    ) -> Result<Vec<Vec<u8>>, CardDecryptionError> {
        let locations = self
            .secret_decryption
            .try_read_locations()
            .map_err(|error| reader_error(&error))?;
        self.note(&race_line(&locations, subject.purpose));
        self.secret_decryption
            .try_release_cards(&locations)
            .map_err(|error| reader_error(&error))?;
        let outcomes = self
            .secret_decryption
            .try_ask_locations(&locations, subject, &plaintext_decision)
            .map_err(|error| reader_error(&error))?;
        let refusal = CardDecryptionError::Refusal {
            purpose: subject.purpose.to_owned(),
            locations: location_names(&locations),
        };
        let Some(winner) = maybe_winner(&outcomes) else {
            return Err(refusal);
        };
        let (Some(location), PlaintextAnswer::Plaintexts { plaintexts }) =
            (locations.get(winner.position), &winner.answer)
        else {
            return Err(refusal);
        };
        self.note(&decryption_line(location, subject.purpose));
        Ok(plaintexts.clone())
    }

    fn try_gather_recipients(
        &self,
        need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
    ) -> Result<Vec<CardRecipient>, CardDecryptionError> {
        let locations = self
            .secret_decryption
            .try_read_locations()
            .map_err(|error| reader_error(&error))?;
        if need(&[]) == RecipientNeed::Satisfied {
            return Ok(Vec::new());
        }
        self.secret_decryption
            .try_release_cards(&locations)
            .map_err(|error| reader_error(&error))?;
        self.note(&key_request_line(&locations));
        let decision =
            |answers: &[LocationRecipients]| need_decision(need(&gathered_recipients(answers)));
        let answers = self
            .secret_decryption
            .try_ask_recipients(&locations, &decision)
            .map_err(|error| reader_error(&error))?;
        Ok(gathered_recipients(&answers))
    }

    fn try_await_session(
        &self,
        location: &TokenLocation,
    ) -> Result<Session<C>, CardDecryptionError> {
        let mut announcement_presence = false;
        loop {
            let outcome = self
                .secret_decryption
                .try_open_session(location)
                .map_err(|error| reader_error(&error))?;
            match outcome {
                SessionOutcome::Session { session } => return Ok(session),
                SessionOutcome::Absence { cause } => {
                    if !announcement_presence {
                        announcement_presence = true;
                        self.note(&format_args!(
                            "cymenixos: {location}: waiting for a card ({cause})"
                        ));
                    }
                    self.clock.pause(CARD_PAUSE);
                }
            }
        }
    }

    fn try_decrypt_here(
        &self,
        location: &TokenLocation,
        subject: &DecryptionSubject<'_>,
    ) -> Result<Vec<Vec<u8>>, CardDecryptionError> {
        let session = self.try_await_session(location)?;
        let keys = session
            .try_find_keys(subject.encrypted_files)
            .map_err(|error| reader_error(&error))?;
        if keys.tokens.is_empty() {
            return Err(CardDecryptionError::KeyAbsence {
                location: location.to_string(),
                subject: readable_subject(subject.encrypted_files),
            });
        }
        let card_lines = card_lines(&keys.slot_text, &keys.serial_text);
        let prompt = |maybe_refusal| pin_prompt(subject.purpose, &card_lines, maybe_refusal);
        let tokens = self.try_log_in_tokens(&session, location, &keys.tokens, &prompt)?;
        self.card_notice
            .show(&touch_notice_text(subject.purpose, &card_lines));
        let outcomes = session.try_ask_tokens(&tokens, subject, TOUCH_RETRIES, &plaintext_decision);
        self.card_notice.close();
        first_plaintexts(outcomes.map_err(|error| reader_error(&error))?)
    }

    fn try_log_in_tokens(
        &self,
        session: &Session<C>,
        location: &TokenLocation,
        tokens: &[usize],
        prompt: &dyn Fn(Option<PinTries>) -> String,
    ) -> Result<Vec<usize>, CardDecryptionError> {
        let Some((first, others)) = tokens.split_first() else {
            return Ok(Vec::new());
        };
        let pin = self.try_log_in_first(session, location, *first, prompt)?;
        let mut accepted_tokens = vec![*first];
        for token in others {
            match session
                .try_log_in(*token, &pin)
                .map_err(|error| reader_error(&error))?
            {
                PinAnswer::Acceptance => accepted_tokens.push(*token),
                PinAnswer::Refusal { .. } => self.note(&format_args!(
                    "cymenixos: a second card of {location} refuses the PIN the first card \
                     accepted; it stays out of this race"
                )),
            }
        }
        Ok(accepted_tokens)
    }

    fn try_log_in_first(
        &self,
        session: &Session<C>,
        location: &TokenLocation,
        token: usize,
        prompt: &dyn Fn(Option<PinTries>) -> String,
    ) -> Result<String, CardDecryptionError> {
        let pin_error = |description: String| CardDecryptionError::Pin {
            location: location.to_string(),
            description,
        };
        let mut maybe_refusal = None;
        loop {
            if maybe_refusal == Some(PinTries::Locked) {
                let description = "locked after wrong PINs. Only its PUK unlocks it";
                return Err(pin_error(description.to_owned()));
            }
            let pin = self
                .passphrase_source
                .try_read_pin(&prompt(maybe_refusal))
                .map_err(|error| pin_error(error.to_string()))?;
            match session
                .try_log_in(token, &pin)
                .map_err(|error| reader_error(&error))?
            {
                PinAnswer::Acceptance => return Ok(pin),
                PinAnswer::Refusal { tries } => maybe_refusal = Some(tries),
            }
        }
    }
}

fn first_plaintexts(outcomes: Vec<PlaintextOutcome>) -> Result<Vec<Vec<u8>>, CardDecryptionError> {
    let mut failure = CardDecryptionError::AnswerAbsence;
    for outcome in outcomes {
        match outcome.answer {
            PlaintextAnswer::Plaintexts { plaintexts } => return Ok(plaintexts),
            PlaintextAnswer::Failure { description } => {
                failure = CardDecryptionError::Reader { description };
            }
        }
    }
    Err(failure)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::card::access::answered_need;
    use crate::fixture::card_decryption::card_decryption_factory;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::secret::decryption::SecretDecryptionFixture;
    use crate::fixture::secret::token_session::TokenSessionFixture;

    fn decryption_here(session: TokenSessionFixture) -> CardDecryption<CompositionFixture> {
        let reach = DecryptionReach::Location {
            location: TokenLocation::Here,
        };
        card_decryption_factory(reach, SecretDecryptionFixture::with_session(session))
    }

    fn request_factory() -> DecryptionRequest {
        DecryptionRequest {
            purpose: Some("the passphrase of the disks of oro".to_owned()),
            encrypted_files: vec!["passphrase.age".to_owned()],
        }
    }

    fn plaintext(text: &str) -> PlaintextAnswer {
        PlaintextAnswer::Plaintexts {
            plaintexts: vec![text.as_bytes().to_vec()],
        }
    }

    fn failure(description: &str) -> PlaintextAnswer {
        PlaintextAnswer::Failure {
            description: description.to_owned(),
        }
    }

    #[test]
    fn a_location_waits_until_its_card_is_plugged_in_and_says_so_once() {
        let session = TokenSessionFixture::with_answers(&[plaintext("secret")]);
        let decryption = decryption_here(session.with_absences(2));

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(plaintexts, Ok(vec![b"secret".to_vec()]));
        assert_eq!(decryption.clock.elapsed_time(), 2 * CARD_PAUSE);
        assert_eq!(
            decryption.activity_log.lines(),
            vec!["cymenixos: the card here: waiting for a card (no token)".to_owned()]
        );
    }

    #[test]
    fn a_refused_pin_is_asked_again_and_two_cards_need_one_pin_and_one_window() {
        let session = TokenSessionFixture::with_answers(&[plaintext("first"), plaintext("second")])
            .with_pin_answers(&[PinAnswer::Refusal {
                tries: PinTries::Low,
            }]);
        let decryption = decryption_here(session.clone());

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(plaintexts, Ok(vec![b"first".to_vec()]));
        assert_eq!(session.logins(), vec!["0 123456", "0 123456", "1 123456"]);
        assert_eq!(decryption.card_notice.windows().len(), 2);
    }

    #[test]
    fn a_locked_card_ends_the_decryption_without_another_pin() {
        let session = TokenSessionFixture::with_answers(&[plaintext("first")]).with_pin_answers(&[
            PinAnswer::Refusal {
                tries: PinTries::Locked,
            },
        ]);
        let decryption = decryption_here(session.clone());

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(
            plaintexts,
            Err(CardDecryptionError::Pin {
                location: "the card here".to_owned(),
                description: "locked after wrong PINs. Only its PUK unlocks it".to_owned(),
            })
        );
        assert_eq!(session.logins().len(), 1);
    }

    #[test]
    fn a_second_card_that_refuses_the_pin_is_asked_for_no_touch() {
        let session = TokenSessionFixture::with_answers(&[plaintext("first"), plaintext("second")])
            .with_pin_answers(&[
                PinAnswer::Acceptance,
                PinAnswer::Refusal {
                    tries: PinTries::Plenty,
                },
            ]);
        let decryption = decryption_here(session.clone());

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(plaintexts, Ok(vec![b"first".to_vec()]));
        assert_eq!(session.tokens(), vec![0]);
    }

    #[test]
    fn a_card_that_answers_after_a_failed_card_still_wins() {
        let session =
            TokenSessionFixture::with_answers(&[failure("PIN refused"), plaintext("secret")]);
        let decryption = decryption_here(session);

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(plaintexts, Ok(vec![b"secret".to_vec()]));
    }

    #[test]
    fn a_decryption_whose_every_card_failed_names_the_last_failure_and_closes_its_window() {
        let session = TokenSessionFixture::with_answers(&[failure("no touch")]);
        let decryption = decryption_here(session);

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(
            plaintexts,
            Err(CardDecryptionError::Reader {
                description: "no touch".to_owned()
            })
        );
        assert_eq!(
            decryption.card_notice.windows().last().map(String::as_str),
            Some("closed")
        );
    }

    #[test]
    fn a_card_without_a_key_of_the_file_is_asked_for_no_pin() {
        let session = TokenSessionFixture::with_answers(&[]);
        let decryption = decryption_here(session.clone());

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(
            plaintexts,
            Err(CardDecryptionError::KeyAbsence {
                location: "the card here".to_owned(),
                subject: "passphrase.age".to_owned(),
            })
        );
        assert_eq!(session.logins(), Vec::<String>::new());
    }

    #[test]
    fn a_race_no_card_wins_names_every_location() {
        let fixture = SecretDecryptionFixture::with_refusal();
        let decryption = card_decryption_factory(DecryptionReach::Race, fixture);

        let plaintexts = decryption.try_decrypt_secrets(&request_factory());

        assert_eq!(
            plaintexts,
            Err(CardDecryptionError::Refusal {
                purpose: "the passphrase of the disks of oro".to_owned(),
                locations: vec!["the card here".to_owned()],
            })
        );
    }

    #[test]
    fn a_card_without_a_key_of_age_is_named_beside_the_recipients_of_the_others() {
        let session = TokenSessionFixture::with_token_recipients(&[
            TokenRecipients {
                serial: "31861924".to_owned(),
                recipients: vec!["age1yubikey1first".to_owned()],
            },
            TokenRecipients {
                serial: "15580510".to_owned(),
                recipients: Vec::new(),
            },
        ]);
        let decryption = decryption_here(session);

        let recipients = decryption.try_read_card_recipients(&answered_need);

        let expectation = CardRecipient {
            serial: "31861924".to_owned(),
            recipient: "age1yubikey1first".to_owned(),
        };
        assert_eq!(recipients, Ok(vec![expectation]));
        assert_eq!(
            decryption.activity_log.lines(),
            vec!["cymenixos: PIV of the card here: card 15580510 has no key of age".to_owned()]
        );
    }

    #[test]
    fn a_gathering_whose_need_is_satisfied_asks_no_card() {
        let recipient = CardRecipient {
            serial: "15580510".to_owned(),
            recipient: "age1yubikey1first".to_owned(),
        };
        let fixture = SecretDecryptionFixture::with_card_recipients("secret", &[recipient]);
        let decryption = card_decryption_factory(DecryptionReach::Race, fixture);

        let satisfied = decryption.try_read_card_recipients(&|_| RecipientNeed::Satisfied);
        let answered = decryption.try_read_card_recipients(&answered_need);

        assert_eq!(satisfied, Ok(Vec::new()));
        assert_eq!(answered.map(|recipients| recipients.len()), Ok(1));
        assert_eq!(decryption.activity_log.lines().len(), 1);
    }
}
