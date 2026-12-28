pub mod parts;

use cryptoki::context::CInitializeArgs;
use cryptoki::context::CInitializeFlags;
use cryptoki::context::Pkcs11;
use cryptoki::error::RvError;
use cryptoki::session::Session;
use cryptoki::session::UserType;
use cryptoki::slot::Slot;
use cryptoki::types::AuthPin;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::source::passphrase::PassphraseSource;

use crate::card_key::CardKey;
use crate::error::Error;
use crate::pin_answer::PinAnswer;
use crate::pin_tries::PinTries;
use crate::token_agreement::parts::TokenAgreementParts;
use crate::token_agreement::token_error;
use crate::token_agreement::try_read_token_keys;
use crate::token_location::TokenLocation;
use crate::token_probe::TokenKeys;
use parts::TokenSessionParts;

pub struct TokenSession<'source, P: PassphraseSource> {
    context: Pkcs11,
    slots: Vec<Slot>,
    location: &'source TokenLocation,
    subject: &'source str,
    passphrase_source: &'source P,
}

fn pin_prompt(subject: &str, card_lines: &str, maybe_refusal: Option<PinTries>) -> String {
    let request = format!(
        "Enter the PIV PIN to decrypt {subject}.\n\n{card_lines}\n\nAfter that, a second window \
         asks you to touch a card."
    );
    match maybe_refusal {
        None => request,
        Some(PinTries::Plenty | PinTries::Locked) => format!("Wrong PIN.\n\n{request}"),
        Some(PinTries::Low) => format!("Wrong PIN. Few tries left.\n\n{request}"),
        Some(PinTries::Final) => {
            format!("Wrong PIN. One try left. The next wrong PIN locks the card.\n\n{request}")
        }
    }
}

fn absence_error(location: &TokenLocation, cause: &impl ToString) -> Error {
    Error::TokenAbsence {
        location: location.to_string(),
        cause: cause.to_string(),
    }
}

impl<'source, P: PassphraseSource> TryFrom<TokenSessionParts<'source, P>>
    for TokenSession<'source, P>
{
    type Error = Error;

    fn try_from(parts: TokenSessionParts<'source, P>) -> Result<Self, Self::Error> {
        let TokenSessionParts {
            module,
            location,
            subject,
            passphrase_source,
        } = parts;
        let context = Pkcs11::new(module).map_err(|error| token_error(location, &error))?;
        let arguments = CInitializeArgs::new(CInitializeFlags::OS_LOCKING_OK);
        context
            .initialize(arguments)
            .map_err(|error| absence_error(location, &error))?;
        let slots = context
            .get_slots_with_token()
            .map_err(|error| absence_error(location, &error))?;
        if slots.is_empty() {
            return Err(absence_error(location, &"no token"));
        }
        Ok(Self {
            context,
            slots,
            location,
            subject,
            passphrase_source,
        })
    }
}

impl<P: PassphraseSource> TokenSession<'_, P> {
    fn try_open_session(&self, token: usize) -> Result<Session, Error> {
        let Some(slot) = self.slots.get(token).copied() else {
            return Err(token_error(self.location, &format!("no token {token}")));
        };
        self.context
            .open_ro_session(slot)
            .map_err(|error| token_error(self.location, &error))
    }

    pub fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Error> {
        let mut card_recipients = Vec::new();
        for (token, slot) in self.slots.iter().enumerate() {
            let token_information = self
                .context
                .get_token_info(*slot)
                .map_err(|error| token_error(self.location, &error))?;
            let serial = token_information.serial_number().trim().to_owned();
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

    pub fn try_serial_text(&self, tokens: &[usize]) -> Result<String, Error> {
        let mut serials = Vec::new();
        for token in tokens {
            let Some(slot) = self.slots.get(*token).copied() else {
                return Err(token_error(self.location, &format!("no token {token}")));
            };
            let token_information = self
                .context
                .get_token_info(slot)
                .map_err(|error| token_error(self.location, &error))?;
            serials.push(token_information.serial_number().trim().to_owned());
        }
        Ok(serials.join(", "))
    }

    fn pin_tries(&self, token: usize) -> Result<PinTries, Error> {
        let Some(slot) = self.slots.get(token).copied() else {
            return Err(token_error(self.location, &format!("no token {token}")));
        };
        let token_information = self
            .context
            .get_token_info(slot)
            .map_err(|error| token_error(self.location, &error))?;
        Ok(PinTries::from(&token_information))
    }

    fn try_read_pin(
        &self,
        card_lines: &str,
        maybe_refusal: Option<PinTries>,
    ) -> Result<String, Error> {
        let prompt = pin_prompt(self.subject, card_lines, maybe_refusal);
        self.passphrase_source
            .try_read_pin(&prompt)
            .map_err(|error| Error::Pin {
                location: self.location.to_string(),
                description: error.to_string(),
            })
    }

    fn try_log_in(&self, token: usize, pin: &str) -> Result<PinAnswer, Error> {
        let session = self.try_open_session(token)?;
        let authentication = AuthPin::from(pin.to_owned());
        match session.login(UserType::User, Some(&authentication)) {
            Ok(()) => Ok(PinAnswer::Acceptance { session }),
            Err(cryptoki::error::Error::Pkcs11(RvError::PinIncorrect, _)) => {
                Ok(PinAnswer::Refusal {
                    tries: self.pin_tries(token)?,
                })
            }
            Err(error) => Err(Error::Pin {
                location: self.location.to_string(),
                description: error.to_string(),
            }),
        }
    }

    pub fn try_log_in_tokens(
        &self,
        tokens: &[usize],
        card_lines: &str,
    ) -> Result<Vec<Session>, Error> {
        let Some((first, others)) = tokens.split_first() else {
            return Ok(Vec::new());
        };
        let mut maybe_refusal = None;
        let (pin, first_session) = loop {
            if maybe_refusal == Some(PinTries::Locked) {
                return Err(Error::Pin {
                    location: self.location.to_string(),
                    description: "locked after wrong PINs. Only its PUK unlocks it".to_owned(),
                });
            }
            let pin = self.try_read_pin(card_lines, maybe_refusal)?;
            match self.try_log_in(*first, &pin)? {
                PinAnswer::Acceptance { session } => break (pin, session),
                PinAnswer::Refusal { tries } => maybe_refusal = Some(tries),
            }
        };
        let mut sessions = vec![first_session];
        for token in others {
            match self.try_log_in(*token, &pin)? {
                PinAnswer::Acceptance { session } => sessions.push(session),
                PinAnswer::Refusal { .. } => eprintln!(
                    "cymenixos: a second card of {} refuses the PIN the first card accepted; it \
                     stays out of this race",
                    self.location
                ),
            }
        }
        Ok(sessions)
    }

    pub fn try_agreement_parts(&self, token: usize) -> Result<TokenAgreementParts, Error> {
        let Some(slot) = self.slots.get(token).copied() else {
            return Err(token_error(self.location, &format!("no token {token}")));
        };
        Ok(TokenAgreementParts {
            context: self.context.clone(),
            slot,
            token,
            location: self.location.clone(),
            subject: self.subject.to_owned(),
        })
    }
}

impl<P: PassphraseSource> TokenKeys for TokenSession<'_, P> {
    fn location(&self) -> String {
        self.location.to_string()
    }

    fn token_count(&self) -> usize {
        self.slots.len()
    }

    fn try_read_keys(&self, token: usize) -> Result<Vec<CardKey>, Error> {
        let session = self.try_open_session(token)?;
        try_read_token_keys(&session, token, self.location)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const CARD_LINES: &str = "Applet: PIV\nSlot: 82, age key\nCards: 31861924, 31631244";

    #[test]
    fn the_request_for_a_pin_names_the_purpose_the_applet_the_slot_and_the_cards() {
        let prompt = pin_prompt("the sealed keys of oro", CARD_LINES, None);

        assert_eq!(
            prompt,
            "Enter the PIV PIN to decrypt the sealed keys of oro.\n\nApplet: PIV\nSlot: 82, age \
             key\nCards: 31861924, 31631244\n\nAfter that, a second window asks you to touch a \
             card."
        );
    }

    #[test]
    fn a_wrong_pin_heads_the_next_request_with_the_tries_the_card_has_left() {
        let subject = "passphrase.age";
        let request = format!(
            "Enter the PIV PIN to decrypt passphrase.age.\n\n{CARD_LINES}\n\nAfter that, a second \
             window asks you to touch a card."
        );

        let plenty = pin_prompt(subject, CARD_LINES, Some(PinTries::Plenty));
        let low = pin_prompt(subject, CARD_LINES, Some(PinTries::Low));
        let final_try = pin_prompt(subject, CARD_LINES, Some(PinTries::Final));

        assert_eq!(plenty, format!("Wrong PIN.\n\n{request}"));
        assert_eq!(low, format!("Wrong PIN. Few tries left.\n\n{request}"));
        assert_eq!(
            final_try,
            format!("Wrong PIN. One try left. The next wrong PIN locks the card.\n\n{request}")
        );
    }

    #[test]
    fn a_location_whose_token_fails_to_start_waits_for_a_card() {
        let location = TokenLocation::from("192.168.178.43");

        let error = absence_error(&location, &"CKR_DEVICE_ERROR");

        assert_eq!(
            error,
            Error::TokenAbsence {
                location: "the card in 192.168.178.43".to_owned(),
                cause: "CKR_DEVICE_ERROR".to_owned(),
            }
        );
    }
}
