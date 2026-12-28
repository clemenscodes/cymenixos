use super::decryption_subject::DecryptionSubject;
use super::pin_answer::PinAnswer;
use super::plaintext_outcome::PlaintextOutcome;
use super::token_keys::TokenKeys;
use super::token_recipients::TokenRecipients;
use crate::card::race_decision::RaceDecision;

pub trait TokenSession {
    type Error: core::error::Error;

    fn try_read_token_recipients(&self) -> Result<Vec<TokenRecipients>, Self::Error>;

    fn try_find_keys(&self, encrypted_files: &[String]) -> Result<TokenKeys, Self::Error>;

    fn try_log_in(&self, token: usize, pin: &str) -> Result<PinAnswer, Self::Error>;

    fn try_ask_tokens(
        &self,
        tokens: &[usize],
        request: &DecryptionSubject<'_>,
        touch_retries: u32,
        decision: &dyn Fn(&[PlaintextOutcome]) -> RaceDecision,
    ) -> Result<Vec<PlaintextOutcome>, Self::Error>;
}
