pub mod decision;
pub mod device_announcement;
pub mod device_notice;
pub mod error;
pub mod parts;
pub mod window_text;

use core::cell::RefCell;
use core::fmt;
use core::time::Duration;
use std::sync::Mutex;
use std::sync::MutexGuard;

use crate::card::race_decision::RaceDecision;
use crate::composition::Composition;
use crate::port::activity_log::ActivityLog;
use crate::port::card_notice::CardNotice;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CardRoute;
use crate::port::card_reader::CredentialAbsence;
use crate::port::card_reader::assertion_outcome::AssertionOutcome;
use crate::port::card_reader::card_device::CardDevice;
use crate::port::card_reader::card_location::CardLocation;
use crate::port::card_reader::card_reach::CardReach;
use crate::port::card_reader::card_request::CardRequest;
use crate::port::card_reader::credential_outcome::CredentialOutcome;
use crate::port::card_reader::device_outcome::DeviceOutcome;
use crate::port::card_reader::location_answer::LocationAnswer;
use crate::port::card_reader::location_outcome::LocationOutcome;
use crate::port::card_reader::secret_pair::SecretPair;
use crate::port::clock::Clock;
use crate::port::source::passphrase::PassphraseSource;
use decision::answer_presence;
use decision::collected_secrets;
use decision::device_decision;
use decision::device_secrets;
use decision::location_decision;
use decision::maybe_winner;
use decision::merged_outcomes;
use decision::repeated_positions;
use device_announcement::DeviceAnnouncement;
use device_notice::DeviceNotice;
use error::CardRaceError;
use error::reader_error;
use parts::CardRaceParts;
use window_text::PinRefusal;
use window_text::credential_pin_prompt;
use window_text::notice_text;

const CREDENTIAL_SALT: &str = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
const CARD_PAUSE: Duration = Duration::from_secs(1);

pub struct CardRace<C: Composition> {
    reach: CardReach,
    card_reader: C::CardReader,
    passphrase_source: C::PassphraseSource,
    card_notice: C::CardNotice,
    clock: C::Clock,
    activity_log: C::ActivityLog,
    answers: Mutex<Vec<String>>,
    decision: Mutex<RaceDecision>,
}

impl<C: Composition> From<CardRaceParts<C>> for CardRace<C> {
    fn from(parts: CardRaceParts<C>) -> Self {
        let CardRaceParts {
            reach,
            card_reader,
            passphrase_source,
            card_notice,
            clock,
            activity_log,
        } = parts;
        Self {
            reach,
            card_reader,
            passphrase_source,
            card_notice,
            clock,
            activity_log,
            answers: Mutex::new(Vec::new()),
            decision: Mutex::new(RaceDecision::Open),
        }
    }
}

fn state_guard<T>(state: &Mutex<T>) -> MutexGuard<'_, T> {
    match state.lock() {
        Ok(guard) => guard,
        Err(poisoned) => poisoned.into_inner(),
    }
}

fn positioned_devices(devices: &[CardDevice], positions: &[usize]) -> Vec<CardDevice> {
    positions
        .iter()
        .filter_map(|position| devices.get(*position).cloned())
        .collect()
}

fn absent_positions(outcomes: &[DeviceOutcome]) -> Vec<usize> {
    outcomes
        .iter()
        .filter(|outcome| outcome.assertion == AssertionOutcome::CredentialAbsence)
        .map(|outcome| outcome.position)
        .collect()
}

fn location_names<'location>(locations: impl Iterator<Item = &'location CardLocation>) -> String {
    let names: Vec<String> = locations.map(ToString::to_string).collect();
    names.join(", ")
}

fn answering_names(locations: &[CardLocation], outcomes: &[LocationOutcome]) -> String {
    let mut positions: Vec<usize> = outcomes
        .iter()
        .filter(|outcome| maybe_winner(core::slice::from_ref(*outcome)).is_some())
        .map(|outcome| outcome.position)
        .collect();
    positions.sort_unstable();
    location_names(
        positions
            .iter()
            .filter_map(|position| locations.get(*position)),
    )
}

impl<C: Composition> CardRace<C> {
    #[cfg(test)]
    pub(crate) const fn card_reader(&self) -> &C::CardReader {
        &self.card_reader
    }

    pub fn try_make_credential(&self, relying_party: &str) -> Result<(), CardRaceError> {
        self.try_race(&CardRequest::Credential { relying_party }, &[])
            .map(|_| ())
    }

    pub fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, CardRaceError> {
        let request = CardRequest::Secret {
            challenge,
            absence,
            gathering,
        };
        self.try_race(&request, routes)
    }

    pub fn try_read_secret_pairs(
        &self,
        challenge: &CardChallenge,
        sealing_salt: &str,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<SecretPair>, CardRaceError> {
        let salt = self
            .card_reader
            .try_join_salts(&challenge.salt, sealing_salt)
            .map_err(|error| reader_error(&error))?;
        let joined_challenge = CardChallenge {
            relying_party: challenge.relying_party.clone(),
            salt,
        };
        let secrets = self.try_read_secrets(&joined_challenge, absence, gathering, routes)?;
        secrets
            .iter()
            .map(|secret| {
                self.card_reader
                    .try_split_secret(secret)
                    .map_err(|error| reader_error(&error))
            })
            .collect()
    }

    fn note(&self, line: &impl fmt::Display) {
        self.activity_log.record(&line.to_string());
    }

    fn try_race(
        &self,
        request: &CardRequest<'_>,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, CardRaceError> {
        *state_guard(&self.decision) = RaceDecision::Open;
        state_guard(&self.answers).clear();
        let locations = self
            .card_reader
            .try_open_race(self.reach, request, routes)
            .map_err(|error| reader_error(&error))?;
        if self.reach == CardReach::Here {
            return self.try_answer_here(request, DeviceNotice::Silent);
        }
        self.card_notice.show(&notice_text(request, 0));
        let secrets = if locations.len() == 1 {
            self.try_answer_here(request, DeviceNotice::Shown)
        } else {
            self.try_race_locations(request, &locations)
        };
        self.card_notice.close();
        secrets
    }

    fn try_race_locations(
        &self,
        request: &CardRequest<'_>,
        locations: &[CardLocation],
    ) -> Result<Vec<String>, CardRaceError> {
        let names = location_names(locations.iter());
        self.note(&format_args!("cymenixos: FIDO2 race: {names}"));
        let local_answer = || match self.try_answer_here(request, DeviceNotice::Shown) {
            Ok(secrets) => LocationAnswer::Secrets { secrets },
            Err(error) => LocationAnswer::Failure {
                description: error.to_string(),
            },
        };
        let decision = |outcomes: &[LocationOutcome]| self.decide_race(request, outcomes);
        let outcomes = self
            .card_reader
            .try_ask_locations(request, locations, &local_answer, &decision)
            .map_err(|error| reader_error(&error))?;
        let answering_outcomes = match request.gathering() {
            CardGathering::Race => maybe_winner(&outcomes).into_iter().cloned().collect(),
            CardGathering::Collection { .. } => outcomes,
        };
        let secrets = collected_secrets(&answering_outcomes);
        if secrets.is_empty() {
            return Err(CardRaceError::AnswerAbsence { locations: names });
        }
        let answering_names = answering_names(locations, &answering_outcomes);
        self.note(&format_args!(
            "cymenixos: FIDO2 answered: {answering_names}"
        ));
        Ok(secrets)
    }

    fn decide_race(&self, request: &CardRequest<'_>, outcomes: &[LocationOutcome]) -> RaceDecision {
        if *state_guard(&self.decision) == RaceDecision::Closed {
            return RaceDecision::Closed;
        }
        let gathering = request.gathering();
        let latest_answer = outcomes
            .last()
            .is_some_and(|latest| maybe_winner(core::slice::from_ref(latest)).is_some());
        if gathering != CardGathering::Race && latest_answer {
            self.announce_answers(request, &collected_secrets(outcomes));
        }
        let decision = location_decision(gathering, outcomes);
        if decision == RaceDecision::Closed {
            *state_guard(&self.decision) = RaceDecision::Closed;
            if outcomes.iter().all(|outcome| outcome.position != 0) {
                self.passphrase_source.stop_requests();
            }
        }
        decision
    }

    fn announce_answers(&self, request: &CardRequest<'_>, secrets: &[String]) {
        let mut answers = state_guard(&self.answers);
        let earlier = answers.len();
        for secret in secrets {
            if !answers.contains(secret) {
                answers.push(secret.clone());
            }
        }
        if answers.len() > earlier {
            self.card_notice.show(&notice_text(request, answers.len()));
        }
    }

    fn try_answer_here(
        &self,
        request: &CardRequest<'_>,
        notice: DeviceNotice,
    ) -> Result<Vec<String>, CardRaceError> {
        let announcement = DeviceAnnouncement {
            notice,
            request: *request,
        };
        match *request {
            CardRequest::Credential { relying_party } => {
                let challenge = CardChallenge {
                    relying_party: relying_party.to_owned(),
                    salt: CREDENTIAL_SALT.to_owned(),
                };
                let absence = CredentialAbsence::Creation;
                let secrets = self.try_read_devices(&challenge, absence, &announcement)?;
                if secrets.is_empty() {
                    return Err(CardRaceError::CredentialAbsence {
                        relying_party: relying_party.to_owned(),
                    });
                }
                Ok(vec![relying_party.to_owned()])
            }
            CardRequest::Secret {
                challenge, absence, ..
            } => self.try_read_devices(challenge, absence, &announcement),
        }
    }

    fn try_await_devices(&self) -> Result<Vec<CardDevice>, CardRaceError> {
        let mut announcement_presence = false;
        loop {
            let devices = self
                .card_reader
                .try_list_devices()
                .map_err(|error| reader_error(&error))?;
            if !devices.is_empty() {
                return Ok(devices);
            }
            if *state_guard(&self.decision) == RaceDecision::Closed {
                return Err(CardRaceError::Decision);
            }
            if !announcement_presence {
                announcement_presence = true;
                self.note(&"cymenixos: FIDO2 here: waiting for a card");
            }
            self.clock.pause(CARD_PAUSE);
        }
    }

    fn try_ask_round(
        &self,
        devices: &[CardDevice],
        challenge: &CardChallenge,
        announcement: &DeviceAnnouncement<'_>,
    ) -> Result<Vec<DeviceOutcome>, CardRaceError> {
        let gathering = announcement.request.gathering();
        let decision = |outcomes: &[DeviceOutcome]| {
            let latest_answer = outcomes
                .last()
                .is_some_and(|latest| answer_presence(core::slice::from_ref(latest)));
            if announcement.notice == DeviceNotice::Shown
                && gathering != CardGathering::Race
                && latest_answer
            {
                self.announce_answers(&announcement.request, &device_secrets(outcomes));
            }
            device_decision(gathering, outcomes)
        };
        self.card_reader
            .try_ask_devices(devices, challenge, &decision)
            .map_err(|error| reader_error(&error))
    }

    fn try_ask_first_touch(
        &self,
        devices: &[CardDevice],
        challenge: &CardChallenge,
        announcement: &DeviceAnnouncement<'_>,
    ) -> Result<Vec<DeviceOutcome>, CardRaceError> {
        let relying_party = &challenge.relying_party;
        for device in devices {
            self.note(&format_args!(
                "{device}: reads the hmac-secret of the relying party {relying_party}. No PIN, \
                 touch the card."
            ));
        }
        self.try_ask_round(devices, challenge, announcement)
    }

    fn try_read_devices(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        announcement: &DeviceAnnouncement<'_>,
    ) -> Result<Vec<String>, CardRaceError> {
        let devices = self.try_await_devices()?;
        let mut outcomes = self.try_ask_first_touch(&devices, challenge, announcement)?;
        let mut errors = Vec::new();
        if absence == CredentialAbsence::Creation {
            let mut positions = Vec::new();
            for position in absent_positions(&outcomes) {
                let Some(device) = devices.get(position) else {
                    continue;
                };
                match self.try_create_credential(device, &challenge.relying_party) {
                    Ok(()) => positions.push(position),
                    Err(error) => errors.push(error),
                }
            }
            let credential_devices = positioned_devices(&devices, &positions);
            let renewed_outcomes =
                self.try_ask_first_touch(&credential_devices, challenge, announcement)?;
            outcomes = merged_outcomes(outcomes, &positions, renewed_outcomes);
        }
        let outcomes = self.try_repeat_touches(&devices, challenge, announcement, outcomes)?;
        let secrets = device_secrets(&outcomes);
        if secrets.is_empty() && !errors.is_empty() {
            return Err(CardRaceError::Cards {
                descriptions: errors.iter().map(ToString::to_string).collect(),
            });
        }
        for error in &errors {
            self.note(&format_args!("error: {error}"));
        }
        Ok(secrets)
    }

    fn try_repeat_touches(
        &self,
        devices: &[CardDevice],
        challenge: &CardChallenge,
        announcement: &DeviceAnnouncement<'_>,
        mut outcomes: Vec<DeviceOutcome>,
    ) -> Result<Vec<DeviceOutcome>, CardRaceError> {
        let relying_party = &challenge.relying_party;
        loop {
            let gathering = announcement.request.gathering();
            let missing_positions = repeated_positions(gathering, self.reach, &outcomes);
            if missing_positions.is_empty() || *state_guard(&self.decision) == RaceDecision::Closed
            {
                return Ok(outcomes);
            }
            self.clock.pause(CARD_PAUSE);
            let missing_devices = positioned_devices(devices, &missing_positions);
            for device in &missing_devices {
                self.note(&format_args!(
                    "{device}: missed its touch; touch the card for the relying party \
                     {relying_party}."
                ));
            }
            let repeated_outcomes =
                self.try_ask_round(&missing_devices, challenge, announcement)?;
            outcomes = merged_outcomes(outcomes, &missing_positions, repeated_outcomes);
        }
    }

    fn try_create_credential(
        &self,
        device: &CardDevice,
        relying_party: &str,
    ) -> Result<(), CardRaceError> {
        self.note(&format_args!(
            "{device}: retains no credential of the relying party {relying_party}."
        ));
        self.note(&format_args!(
            "{device}: makes the resident credential of the relying party {relying_party}. It \
             asks for the FIDO2 PIN of the card, not its PIV PIN, and for a touch."
        ));
        let mut refusal = PinRefusal::Absence;
        loop {
            let prompt = credential_pin_prompt(device, relying_party, refusal);
            let failure = RefCell::new(None);
            let pin = || {
                self.card_notice.close();
                self.passphrase_source
                    .try_read_pin(&prompt)
                    .map_err(|error| failure.replace(Some(error.to_string())))
                    .ok()
            };
            let outcome = self
                .card_reader
                .try_make_device_credential(device, relying_party, &pin);
            if let Some(description) = failure.take() {
                return Err(CardRaceError::Passphrase { description });
            }
            match outcome.map_err(|error| reader_error(&error))? {
                CredentialOutcome::Creation => return Ok(()),
                CredentialOutcome::PinRefusal => {
                    self.note(&format_args!(
                        "{device}: refused the FIDO2 PIN. It asks again."
                    ));
                    refusal = PinRefusal::Presence;
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::card_race::card_race_factory;
    use crate::fixture::card_reader::CardReaderFixture;

    fn challenge_factory() -> CardChallenge {
        CardChallenge {
            relying_party: "oro".to_owned(),
            salt: CREDENTIAL_SALT.to_owned(),
        }
    }

    fn secrets_answer(secrets: &[&str]) -> LocationAnswer {
        LocationAnswer::Secrets {
            secrets: secrets.iter().copied().map(str::to_owned).collect(),
        }
    }

    #[test]
    fn a_request_waits_until_a_card_is_plugged_in_and_says_so_once() {
        let card_reader = CardReaderFixture::with_secrets(&["first"]).with_empty_listings(3);
        let race = card_race_factory(CardReach::Everywhere, card_reader);

        let secrets = race.try_read_secrets(
            &challenge_factory(),
            CredentialAbsence::Omission,
            CardGathering::Race,
            &[],
        );

        assert_eq!(secrets, Ok(vec!["first".to_owned()]));
        assert_eq!(race.clock.elapsed_time(), 3 * CARD_PAUSE);
        let waiting_lines = race
            .activity_log
            .lines()
            .into_iter()
            .filter(|line| line == "cymenixos: FIDO2 here: waiting for a card")
            .count();
        assert_eq!(waiting_lines, 1);
    }

    #[test]
    fn a_card_that_missed_its_touch_is_asked_again_after_a_pause() {
        let card_reader = CardReaderFixture::with_secrets(&["first"]).with_missed_touches(2);
        let race = card_race_factory(CardReach::Everywhere, card_reader);

        let secrets = race.try_read_secrets(
            &challenge_factory(),
            CredentialAbsence::Omission,
            CardGathering::Race,
            &[],
        );

        assert_eq!(secrets, Ok(vec!["first".to_owned()]));
        assert_eq!(race.clock.elapsed_time(), 2 * CARD_PAUSE);
    }

    #[test]
    fn a_refused_pin_is_asked_again_until_the_card_accepts_it() {
        let card_reader = CardReaderFixture::default().with_refused_pins(1);
        let race = card_race_factory(CardReach::Everywhere, card_reader);

        let outcome = race.try_make_credential("oro");

        assert_eq!(outcome, Ok(()));
        assert_eq!(race.card_reader.pins(), vec!["123456", "123456"]);
    }

    #[test]
    fn the_first_location_that_answers_wins_and_closes_the_race() {
        let card_reader = CardReaderFixture::with_secrets(&["here"])
            .with_remote_answers(&[secrets_answer(&["second"]), secrets_answer(&["third"])]);
        let race = card_race_factory(CardReach::Everywhere, card_reader);

        let secrets = race.try_read_secrets(
            &challenge_factory(),
            CredentialAbsence::Omission,
            CardGathering::Race,
            &[],
        );

        assert_eq!(secrets, Ok(vec!["second".to_owned()]));
        assert_eq!(
            race.card_reader.decisions(),
            vec![
                RaceDecision::Closed,
                RaceDecision::Closed,
                RaceDecision::Closed
            ]
        );
        assert_eq!(
            race.activity_log.lines().last().map(String::as_str),
            Some("cymenixos: FIDO2 answered: machine-1")
        );
    }

    #[test]
    fn a_collection_counts_every_answer_in_its_window_and_ends_with_the_declared_count() {
        let card_reader = CardReaderFixture::with_secrets(&["here"])
            .with_remote_answers(&[secrets_answer(&["second"])]);
        let race = card_race_factory(CardReach::Everywhere, card_reader);

        let secrets = race.try_read_secrets(
            &challenge_factory(),
            CredentialAbsence::Omission,
            CardGathering::Collection { card_count: 2 },
            &[],
        );

        assert_eq!(secrets, Ok(vec!["here".to_owned(), "second".to_owned()]));
        assert_eq!(
            race.card_reader.decisions(),
            vec![RaceDecision::Open, RaceDecision::Closed]
        );
        let windows = race.card_notice.windows();
        let answered = |count: usize| {
            windows
                .iter()
                .any(|window| window.contains(&format!("Answered: {count} of 2")))
        };
        assert!(answered(0) && answered(1) && answered(2));
        assert_eq!(windows.last().map(String::as_str), Some("closed"));
    }

    #[test]
    fn a_race_that_no_location_answers_names_every_location() {
        let failure = LocationAnswer::Failure {
            description: "connection refused".to_owned(),
        };
        let card_reader = CardReaderFixture::default().with_remote_answers(&[failure]);
        let race = card_race_factory(CardReach::Everywhere, card_reader);

        let secrets = race.try_read_secrets(
            &challenge_factory(),
            CredentialAbsence::Omission,
            CardGathering::Race,
            &[],
        );

        assert_eq!(
            secrets,
            Err(CardRaceError::AnswerAbsence {
                locations: "here, machine-1".to_owned()
            })
        );
    }

    #[test]
    fn a_request_of_another_machine_shows_no_window() {
        let race = card_race_factory(CardReach::Here, CardReaderFixture::with_secrets(&["first"]));

        let secrets = race.try_read_secrets(
            &challenge_factory(),
            CredentialAbsence::Omission,
            CardGathering::Collection { card_count: 0 },
            &[],
        );

        assert_eq!(secrets, Ok(vec!["first".to_owned()]));
        assert_eq!(race.card_notice.windows(), Vec::<String>::new());
    }
}
