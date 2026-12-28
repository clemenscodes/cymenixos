use core::cell::RefCell;
use std::collections::VecDeque;
use std::rc::Rc;

use crate::card::race_decision::RaceDecision;
use crate::fixture::error::FixtureError;
use crate::port::secret::decryption::decryption_subject::DecryptionSubject;
use crate::port::secret::decryption::pin_answer::PinAnswer;
use crate::port::secret::decryption::plaintext_answer::PlaintextAnswer;
use crate::port::secret::decryption::plaintext_outcome::PlaintextOutcome;
use crate::port::secret::decryption::token_keys::TokenKeys;
use crate::port::secret::decryption::token_recipients::TokenRecipients;
use crate::port::secret::decryption::token_session::TokenSession;

#[derive(Debug, Default)]
struct TokenScript {
    absences: usize,
    pin_answers: VecDeque<PinAnswer>,
    logins: Vec<String>,
    tokens: Vec<usize>,
}

#[derive(Clone, Debug, Default)]
pub struct TokenSessionFixture {
    answers: Vec<PlaintextAnswer>,
    token_recipients: Vec<TokenRecipients>,
    script: Rc<RefCell<TokenScript>>,
}

impl TokenSessionFixture {
    pub fn with_answers(answers: &[PlaintextAnswer]) -> Self {
        Self {
            answers: answers.to_vec(),
            ..Self::default()
        }
    }

    pub fn with_token_recipients(token_recipients: &[TokenRecipients]) -> Self {
        Self {
            token_recipients: token_recipients.to_vec(),
            ..Self::default()
        }
    }

    pub fn with_absences(self, count: usize) -> Self {
        self.script.borrow_mut().absences = count;
        self
    }

    pub fn with_pin_answers(self, pin_answers: &[PinAnswer]) -> Self {
        self.script
            .borrow_mut()
            .pin_answers
            .extend(pin_answers.iter().copied());
        self
    }

    pub fn take_absence(&self) -> bool {
        let mut script = self.script.borrow_mut();
        let presence = script.absences > 0;
        script.absences = script.absences.saturating_sub(1);
        presence
    }

    pub fn logins(&self) -> Vec<String> {
        self.script.borrow().logins.clone()
    }

    pub fn tokens(&self) -> Vec<usize> {
        self.script.borrow().tokens.clone()
    }
}

impl TokenSession for TokenSessionFixture {
    type Error = FixtureError;

    fn try_read_token_recipients(&self) -> Result<Vec<TokenRecipients>, Self::Error> {
        Ok(self.token_recipients.clone())
    }

    fn try_find_keys(&self, _: &[String]) -> Result<TokenKeys, Self::Error> {
        Ok(TokenKeys {
            tokens: (0..self.answers.len()).collect(),
            slot_text: "82".to_owned(),
            serial_text: "31861924".to_owned(),
        })
    }

    fn try_log_in(&self, token: usize, pin: &str) -> Result<PinAnswer, Self::Error> {
        let mut script = self.script.borrow_mut();
        script.logins.push(format!("{token} {pin}"));
        Ok(script
            .pin_answers
            .pop_front()
            .unwrap_or(PinAnswer::Acceptance))
    }

    fn try_ask_tokens(
        &self,
        tokens: &[usize],
        _: &DecryptionSubject<'_>,
        _: u32,
        decision: &dyn Fn(&[PlaintextOutcome]) -> RaceDecision,
    ) -> Result<Vec<PlaintextOutcome>, Self::Error> {
        self.script.borrow_mut().tokens.extend(tokens);
        let mut outcomes = Vec::new();
        for (position, answer) in self.answers.iter().enumerate() {
            if !tokens.contains(&position) {
                continue;
            }
            outcomes.push(PlaintextOutcome {
                position,
                answer: answer.clone(),
            });
            if decision(&outcomes) == RaceDecision::Closed {
                break;
            }
        }
        Ok(outcomes)
    }
}
