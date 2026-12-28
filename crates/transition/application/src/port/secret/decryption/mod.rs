pub mod card_recipient;
pub mod decryption_request;
pub mod decryption_subject;
pub mod location_recipients;
pub mod pin_answer;
pub mod pin_tries;
pub mod plaintext_answer;
pub mod plaintext_outcome;
pub mod recipient_need;
pub mod session_outcome;
pub mod token_keys;
pub mod token_location;
pub mod token_recipients;
pub mod token_session;

use crate::card::race_decision::RaceDecision;
use card_recipient::CardRecipient;
use decryption_subject::DecryptionSubject;
use location_recipients::LocationRecipients;
use plaintext_outcome::PlaintextOutcome;
use session_outcome::SessionOutcome;
use token_location::TokenLocation;
use token_session::TokenSession;

pub trait SecretDecryption {
    type Error: core::error::Error;
    type Session: TokenSession;

    fn try_read_locations(&self) -> Result<Vec<TokenLocation>, Self::Error>;

    fn try_release_cards(&self, locations: &[TokenLocation]) -> Result<(), Self::Error>;

    fn watch_input(&self);

    fn try_ask_locations(
        &self,
        locations: &[TokenLocation],
        subject: &DecryptionSubject<'_>,
        decision: &dyn Fn(&[PlaintextOutcome]) -> RaceDecision,
    ) -> Result<Vec<PlaintextOutcome>, Self::Error>;

    fn try_ask_recipients(
        &self,
        locations: &[TokenLocation],
        decision: &dyn Fn(&[LocationRecipients]) -> RaceDecision,
    ) -> Result<Vec<LocationRecipients>, Self::Error>;

    fn try_open_session(
        &self,
        location: &TokenLocation,
    ) -> Result<SessionOutcome<Self::Session>, Self::Error>;

    fn try_decrypt_with_identity(
        &self,
        identity_file: &str,
        encrypted_files: &[String],
    ) -> Result<Vec<Vec<u8>>, Self::Error>;

    fn try_read_identity_recipients(
        &self,
        identity_file: &str,
    ) -> Result<Vec<CardRecipient>, Self::Error>;
}
