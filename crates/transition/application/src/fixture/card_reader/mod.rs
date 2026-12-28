use std::sync::Mutex;

use crate::card::race_decision::RaceDecision;
use crate::fixture::error::FixtureError;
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

#[derive(Debug, Default)]
pub struct CardReaderFixture {
    secrets: Mutex<Vec<String>>,
    remote_answers: Vec<LocationAnswer>,
    empty_listings: Mutex<usize>,
    missed_touches: Mutex<usize>,
    refused_pins: Mutex<usize>,
    credentials: Mutex<Vec<String>>,
    challenges: Mutex<Vec<CardChallenge>>,
    gatherings: Mutex<Vec<CardGathering>>,
    routes: Mutex<Vec<Vec<CardRoute>>>,
    sealing_salts: Mutex<Vec<String>>,
    pins: Mutex<Vec<String>>,
    decisions: Mutex<Vec<RaceDecision>>,
}

fn records<T: Clone>(journal: &Mutex<Vec<T>>) -> Vec<T> {
    journal
        .lock()
        .map(|records| records.clone())
        .unwrap_or_default()
}

fn note<T>(journal: &Mutex<Vec<T>>, record: T) {
    if let Ok(mut records) = journal.lock() {
        records.push(record);
    }
}

fn take_repetition(repetitions: &Mutex<usize>) -> bool {
    repetitions.lock().is_ok_and(|mut remainder| {
        let presence = *remainder > 0;
        *remainder = remainder.saturating_sub(1);
        presence
    })
}

impl CardReaderFixture {
    pub fn with_secrets(secrets: &[&str]) -> Self {
        Self {
            secrets: Mutex::new(secrets.iter().copied().map(str::to_owned).collect()),
            ..Self::default()
        }
    }

    pub fn with_remote_answers(self, remote_answers: &[LocationAnswer]) -> Self {
        Self {
            remote_answers: remote_answers.to_vec(),
            ..self
        }
    }

    pub fn with_empty_listings(self, count: usize) -> Self {
        Self {
            empty_listings: Mutex::new(count),
            ..self
        }
    }

    pub fn with_missed_touches(self, count: usize) -> Self {
        Self {
            missed_touches: Mutex::new(count),
            ..self
        }
    }

    pub fn with_refused_pins(self, count: usize) -> Self {
        Self {
            refused_pins: Mutex::new(count),
            ..self
        }
    }

    pub fn credentials(&self) -> Vec<String> {
        records(&self.credentials)
    }

    pub fn challenges(&self) -> Vec<CardChallenge> {
        records(&self.challenges)
    }

    pub fn gatherings(&self) -> Vec<CardGathering> {
        records(&self.gatherings)
    }

    pub fn routes(&self) -> Vec<Vec<CardRoute>> {
        records(&self.routes)
    }

    pub fn sealing_salts(&self) -> Vec<String> {
        records(&self.sealing_salts)
    }

    pub fn pins(&self) -> Vec<String> {
        records(&self.pins)
    }

    pub fn decisions(&self) -> Vec<RaceDecision> {
        records(&self.decisions)
    }

    fn assertion_outcome(&self, device: &CardDevice) -> AssertionOutcome {
        if take_repetition(&self.missed_touches) {
            return AssertionOutcome::Refusal;
        }
        records(&self.secrets)
            .into_iter()
            .find(|secret| device.path == *secret)
            .map_or(AssertionOutcome::CredentialAbsence, |secret| {
                AssertionOutcome::Secrets {
                    secrets: vec![secret],
                }
            })
    }
}

impl CardReader for CardReaderFixture {
    type Error = FixtureError;

    fn try_open_race(
        &self,
        reach: CardReach,
        request: &CardRequest<'_>,
        routes: &[CardRoute],
    ) -> Result<Vec<CardLocation>, Self::Error> {
        match *request {
            CardRequest::Credential { relying_party } => {
                note(&self.credentials, relying_party.to_owned());
            }
            CardRequest::Secret {
                challenge,
                absence,
                gathering,
            } => {
                note(&self.challenges, challenge.clone());
                note(&self.gatherings, gathering);
                note(&self.routes, routes.to_vec());
                if absence == CredentialAbsence::Creation {
                    let record = format!("{} where absent", challenge.relying_party);
                    note(&self.credentials, record);
                }
            }
        }
        let mut locations = vec![CardLocation::Here];
        if reach == CardReach::Everywhere {
            for position in 1..=self.remote_answers.len() {
                locations.push(CardLocation::Machine {
                    name: format!("machine-{position}"),
                });
            }
        }
        Ok(locations)
    }

    fn try_ask_locations(
        &self,
        _: &CardRequest<'_>,
        _: &[CardLocation],
        local_answer: &(dyn Fn() -> LocationAnswer + Sync),
        decision: &dyn Fn(&[LocationOutcome]) -> RaceDecision,
    ) -> Result<Vec<LocationOutcome>, Self::Error> {
        let mut outcomes = Vec::new();
        for (offset, answer) in self.remote_answers.iter().enumerate() {
            outcomes.push(LocationOutcome {
                position: offset + 1,
                answer: answer.clone(),
            });
            note(&self.decisions, decision(&outcomes));
        }
        outcomes.push(LocationOutcome {
            position: 0,
            answer: local_answer(),
        });
        note(&self.decisions, decision(&outcomes));
        Ok(outcomes)
    }

    fn try_list_devices(&self) -> Result<Vec<CardDevice>, Self::Error> {
        if take_repetition(&self.empty_listings) {
            return Ok(Vec::new());
        }
        let mut paths = records(&self.secrets);
        if paths.is_empty() {
            paths.push("card".to_owned());
        }
        Ok(paths
            .into_iter()
            .map(|path| CardDevice {
                path,
                description: "card".to_owned(),
            })
            .collect())
    }

    fn try_ask_devices(
        &self,
        devices: &[CardDevice],
        _: &CardChallenge,
        decision: &dyn Fn(&[DeviceOutcome]) -> RaceDecision,
    ) -> Result<Vec<DeviceOutcome>, Self::Error> {
        let mut outcomes = Vec::new();
        for (position, device) in devices.iter().enumerate() {
            outcomes.push(DeviceOutcome {
                position,
                assertion: self.assertion_outcome(device),
            });
            decision(&outcomes);
        }
        Ok(outcomes)
    }

    fn try_make_device_credential(
        &self,
        device: &CardDevice,
        _: &str,
        pin: &dyn Fn() -> Option<String>,
    ) -> Result<CredentialOutcome, Self::Error> {
        let pin = pin().ok_or_else(|| FixtureError::from("no PIN".to_owned()))?;
        note(&self.pins, pin);
        if take_repetition(&self.refused_pins) {
            return Ok(CredentialOutcome::PinRefusal);
        }
        note(&self.secrets, device.path.clone());
        Ok(CredentialOutcome::Creation)
    }

    fn try_join_salts(&self, salt: &str, sealing_salt: &str) -> Result<String, Self::Error> {
        note(&self.sealing_salts, sealing_salt.to_owned());
        Ok(salt.to_owned())
    }

    fn try_split_secret(&self, secret: &str) -> Result<SecretPair, Self::Error> {
        Ok(SecretPair {
            secret: secret.to_owned(),
            sealing_secret: format!("{secret} sealing"),
        })
    }
}
