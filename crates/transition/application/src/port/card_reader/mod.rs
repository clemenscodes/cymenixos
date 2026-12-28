pub mod assertion_outcome;
pub mod card_device;
pub mod card_location;
pub mod card_reach;
pub mod card_request;
pub mod credential_outcome;
pub mod device_outcome;
pub mod location_answer;
pub mod location_outcome;
pub mod secret_pair;

use crate::card::race_decision::RaceDecision;
use card_device::CardDevice;
use card_location::CardLocation;
use card_reach::CardReach;
use card_request::CardRequest;
use credential_outcome::CredentialOutcome;
use device_outcome::DeviceOutcome;
use location_answer::LocationAnswer;
use location_outcome::LocationOutcome;
use secret_pair::SecretPair;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardChallenge {
    pub relying_party: String,
    pub salt: String,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CredentialAbsence {
    Omission,
    Creation,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardGathering {
    Race,
    Collection { card_count: usize },
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardRoute {
    pub name: String,
    pub program: String,
    pub arguments: Vec<String>,
}

pub trait CardReader: Sync {
    type Error: core::error::Error;

    fn try_open_race(
        &self,
        reach: CardReach,
        request: &CardRequest<'_>,
        routes: &[CardRoute],
    ) -> Result<Vec<CardLocation>, Self::Error>;

    fn try_ask_locations(
        &self,
        request: &CardRequest<'_>,
        locations: &[CardLocation],
        local_answer: &(dyn Fn() -> LocationAnswer + Sync),
        decision: &dyn Fn(&[LocationOutcome]) -> RaceDecision,
    ) -> Result<Vec<LocationOutcome>, Self::Error>;

    fn try_list_devices(&self) -> Result<Vec<CardDevice>, Self::Error>;

    fn try_ask_devices(
        &self,
        devices: &[CardDevice],
        challenge: &CardChallenge,
        decision: &dyn Fn(&[DeviceOutcome]) -> RaceDecision,
    ) -> Result<Vec<DeviceOutcome>, Self::Error>;

    fn try_make_device_credential(
        &self,
        device: &CardDevice,
        relying_party: &str,
        pin: &dyn Fn() -> Option<String>,
    ) -> Result<CredentialOutcome, Self::Error>;

    fn try_join_salts(&self, salt: &str, sealing_salt: &str) -> Result<String, Self::Error>;

    fn try_split_secret(&self, secret: &str) -> Result<SecretPair, Self::Error>;
}
