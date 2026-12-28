use core::cell::RefCell;
use std::sync::mpsc;

use age::Identity;
use cryptoki::context::CInitializeArgs;
use cryptoki::context::CInitializeFlags;
use cryptoki::context::Pkcs11;
use cryptoki::error::Error as TokenError;
use cryptoki::error::RvError;
use cryptoki::session::Session;
use cryptoki::session::UserType;
use cryptoki::slot::Slot;
use cryptoki::slot::TokenInfo;
use cryptoki::types::AuthPin;
use transition_application::card::race_decision::RaceDecision;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::secret::decryption::decryption_subject::DecryptionSubject;
use transition_application::port::secret::decryption::pin_answer::PinAnswer;
use transition_application::port::secret::decryption::pin_tries::PinTries;
use transition_application::port::secret::decryption::plaintext_outcome::PlaintextOutcome;
use transition_application::port::secret::decryption::session_outcome::SessionOutcome;
use transition_application::port::secret::decryption::token_keys::TokenKeys;
use transition_application::port::secret::decryption::token_location::TokenLocation;
use transition_application::port::secret::decryption::token_session;

use crate::card_key::CardKey;
use crate::error::Error;
use crate::plaintext_answer;
use crate::token_agreement::TokenAgreement;
use crate::token_agreement::parts::TokenAgreementParts;
use crate::token_agreement::token_error;
use crate::token_agreement::try_read_token_keys;
use crate::token_identity::TokenIdentity;
use crate::token_probe::TokenKeySource;
use crate::token_probe::TokenProbe;
use crate::try_decrypt_files;
use crate::try_open_document;

pub struct TokenSession {
    context: Pkcs11,
    slots: Vec<Slot>,
    location: TokenLocation,
    logins: RefCell<Vec<Session>>,
}

fn pin_tries(token_information: &TokenInfo) -> PinTries {
    if token_information.user_pin_locked() {
        PinTries::Locked
    } else if token_information.user_pin_final_try() {
        PinTries::Final
    } else if token_information.user_pin_count_low() {
        PinTries::Low
    } else {
        PinTries::Plenty
    }
}

fn try_end_context(
    context: Pkcs11,
    location: &TokenLocation,
    cause: &impl ToString,
) -> Result<SessionOutcome<TokenSession>, Error> {
    context
        .finalize()
        .map_err(|error| token_error(location, &error))?;
    Ok(SessionOutcome::Absence {
        cause: cause.to_string(),
    })
}

impl TokenSession {
    pub fn try_open(module: &str, location: &TokenLocation) -> Result<SessionOutcome<Self>, Error> {
        let context = Pkcs11::new(module).map_err(|error| token_error(location, &error))?;
        let arguments = CInitializeArgs::new(CInitializeFlags::OS_LOCKING_OK);
        if let Err(error) = context.initialize(arguments) {
            return Ok(SessionOutcome::Absence {
                cause: error.to_string(),
            });
        }
        let slots = match context.get_slots_with_token() {
            Ok(slots) if slots.is_empty() => {
                return try_end_context(context, location, &"no token");
            }
            Ok(slots) => slots,
            Err(error) => return try_end_context(context, location, &error),
        };
        Ok(SessionOutcome::Session {
            session: Self {
                context,
                slots,
                location: location.clone(),
                logins: RefCell::new(Vec::new()),
            },
        })
    }

    fn try_find_slot(&self, token: usize) -> Result<Slot, Error> {
        self.slots
            .get(token)
            .copied()
            .ok_or_else(|| token_error(&self.location, &format!("no token {token}")))
    }

    fn try_read_information(&self, token: usize) -> Result<TokenInfo, Error> {
        self.context
            .get_token_info(self.try_find_slot(token)?)
            .map_err(|error| token_error(&self.location, &error))
    }

    fn try_read_serial(&self, token: usize) -> Result<String, Error> {
        let token_information = self.try_read_information(token)?;
        Ok(token_information.serial_number().trim().to_owned())
    }

    fn try_open_token(&self, token: usize) -> Result<Session, Error> {
        self.context
            .open_ro_session(self.try_find_slot(token)?)
            .map_err(|error| token_error(&self.location, &error))
    }
}

impl token_session::TokenSession for TokenSession {
    type Error = Error;

    fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Self::Error> {
        let mut card_recipients = Vec::new();
        for token in 0..self.slots.len() {
            let serial = self.try_read_serial(token)?;
            for card_key in self.try_read_keys(token)? {
                if !card_key.retirement() {
                    continue;
                }
                card_recipients.push(CardRecipient {
                    serial: serial.clone(),
                    recipient: card_key.try_recipient_text()?,
                });
            }
        }
        Ok(card_recipients)
    }

    fn try_find_keys(&self, encrypted_files: &[String]) -> Result<TokenKeys, Self::Error> {
        let probe = TokenProbe::from(self);
        for encrypted_file in encrypted_files {
            let identity = TokenIdentity::from(&probe);
            let identities = [&identity as &dyn Identity];
            try_open_document(encrypted_file, &identities)?;
        }
        let tokens = probe.tokens();
        let mut serials = Vec::new();
        for token in &tokens {
            serials.push(self.try_read_serial(*token)?);
        }
        Ok(TokenKeys {
            tokens,
            slot_text: probe.slot_text(),
            serial_text: serials.join(", "),
        })
    }

    fn try_log_in(&self, token: usize, pin: &str) -> Result<PinAnswer, Self::Error> {
        let session = self.try_open_token(token)?;
        let authentication = AuthPin::from(pin.to_owned());
        match session.login(UserType::User, Some(&authentication)) {
            Ok(()) => {
                self.logins.borrow_mut().push(session);
                Ok(PinAnswer::Acceptance)
            }
            Err(TokenError::Pkcs11(RvError::PinIncorrect, _)) => Ok(PinAnswer::Refusal {
                tries: pin_tries(&self.try_read_information(token)?),
            }),
            Err(error) => Err(Error::Pin {
                location: self.location.to_string(),
                description: error.to_string(),
            }),
        }
    }

    fn try_ask_tokens(
        &self,
        tokens: &[usize],
        subject: &DecryptionSubject<'_>,
        touch_retries: u32,
        decision: &dyn Fn(&[PlaintextOutcome]) -> RaceDecision,
    ) -> Result<Vec<PlaintextOutcome>, Self::Error> {
        let (sender, receiver) = mpsc::channel();
        for token in tokens {
            let parts = TokenAgreementParts {
                context: self.context.clone(),
                slot: self.try_find_slot(*token)?,
                token: *token,
                location: self.location.clone(),
                subject: subject.purpose.to_owned(),
                touch_retries,
            };
            let position = *token;
            let encrypted_files = subject.encrypted_files.to_vec();
            let token_sender = sender.clone();
            std::thread::spawn(move || {
                let agreement = TokenAgreement::from(parts);
                let plaintexts = try_decrypt_files(&agreement, &encrypted_files);
                let outcome = PlaintextOutcome {
                    position,
                    answer: plaintext_answer(plaintexts),
                };
                if token_sender.send(outcome).is_err() {
                    eprintln!("cymenixos: a card answered after the race");
                }
            });
        }
        drop(sender);
        let mut outcomes = Vec::new();
        for outcome in &receiver {
            outcomes.push(outcome);
            if decision(&outcomes) == RaceDecision::Closed {
                break;
            }
        }
        Ok(outcomes)
    }
}

impl TokenKeySource for TokenSession {
    fn location(&self) -> String {
        self.location.to_string()
    }

    fn token_count(&self) -> usize {
        self.slots.len()
    }

    fn try_read_keys(&self, token: usize) -> Result<Vec<CardKey>, Error> {
        let session = self.try_open_token(token)?;
        try_read_token_keys(&session, token, &self.location)
    }
}
