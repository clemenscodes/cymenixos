pub mod parts;

use cryptoki::context::CInitializeArgs;
use cryptoki::context::CInitializeFlags;
use cryptoki::context::Pkcs11;
use cryptoki::session::Session;
use cryptoki::session::UserType;
use cryptoki::slot::Slot;
use cryptoki::types::AuthPin;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::source::passphrase::PassphraseSource;

use crate::card_key::CardKey;
use crate::error::Error;
use crate::token_agreement::parts::TokenAgreementParts;
use crate::token_agreement::token_error;
use crate::token_agreement::try_read_token_keys;
use crate::token_place::TokenPlace;
use crate::token_probe::TokenKeys;
use parts::TokenSessionParts;

pub struct TokenSession<'source, P: PassphraseSource> {
    context: Pkcs11,
    slots: Vec<Slot>,
    place: &'source TokenPlace,
    subject: &'source str,
    passphrase_source: &'source P,
}

fn pin_prompt(place: &TokenPlace, subject: &str) -> String {
    format!("PIN of the PIV of {place} for {subject}")
}

fn absence_error(place: &TokenPlace, cause: &impl ToString) -> Error {
    Error::TokenAbsence {
        place: place.to_string(),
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
            place,
            subject,
            passphrase_source,
        } = parts;
        let context = Pkcs11::new(module).map_err(|error| token_error(place, &error))?;
        let arguments = CInitializeArgs::new(CInitializeFlags::OS_LOCKING_OK);
        context
            .initialize(arguments)
            .map_err(|error| absence_error(place, &error))?;
        let slots = context
            .get_slots_with_token()
            .map_err(|error| absence_error(place, &error))?;
        if slots.is_empty() {
            return Err(absence_error(place, &"no token"));
        }
        Ok(Self {
            context,
            slots,
            place,
            subject,
            passphrase_source,
        })
    }
}

impl<P: PassphraseSource> TokenSession<'_, P> {
    fn try_open_session(&self, token: usize) -> Result<Session, Error> {
        let Some(slot) = self.slots.get(token).copied() else {
            return Err(token_error(self.place, &format!("no token {token}")));
        };
        self.context
            .open_ro_session(slot)
            .map_err(|error| token_error(self.place, &error))
    }

    pub fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Error> {
        let mut card_recipients = Vec::new();
        for (token, slot) in self.slots.iter().enumerate() {
            let token_information = self
                .context
                .get_token_info(*slot)
                .map_err(|error| token_error(self.place, &error))?;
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

    pub fn try_log_in_tokens(&self, tokens: &[usize]) -> Result<Vec<Session>, Error> {
        let prompt = pin_prompt(self.place, self.subject);
        let pin = self
            .passphrase_source
            .try_read_passphrase(&prompt)
            .map_err(|error| Error::Pin {
                place: self.place.to_string(),
                description: error.to_string(),
            })?;
        let mut sessions = Vec::new();
        for token in tokens {
            let session = self.try_open_session(*token)?;
            let authentication = AuthPin::from(pin.clone());
            session
                .login(UserType::User, Some(&authentication))
                .map_err(|error| Error::Pin {
                    place: self.place.to_string(),
                    description: error.to_string(),
                })?;
            sessions.push(session);
        }
        Ok(sessions)
    }

    pub fn try_agreement_parts(&self, token: usize) -> Result<TokenAgreementParts, Error> {
        let Some(slot) = self.slots.get(token).copied() else {
            return Err(token_error(self.place, &format!("no token {token}")));
        };
        Ok(TokenAgreementParts {
            context: self.context.clone(),
            slot,
            token,
            place: self.place.clone(),
            subject: self.subject.to_owned(),
        })
    }
}

impl<P: PassphraseSource> TokenKeys for TokenSession<'_, P> {
    fn place(&self) -> String {
        self.place.to_string()
    }

    fn token_count(&self) -> usize {
        self.slots.len()
    }

    fn try_read_keys(&self, token: usize) -> Result<Vec<CardKey>, Error> {
        let session = self.try_open_session(token)?;
        try_read_token_keys(&session, token, self.place)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_request_for_a_pin_names_the_card_and_the_purpose_alone() {
        let place = TokenPlace::Machine {
            name: "oro".to_owned(),
        };

        let prompt = pin_prompt(&place, "the sealed keys of oro");

        assert_eq!(
            prompt,
            "PIN of the PIV of the card in oro for the sealed keys of oro"
        );
    }

    #[test]
    fn a_place_whose_token_fails_to_start_waits_for_a_card() {
        let place = TokenPlace::from("192.168.178.43");

        let error = absence_error(&place, &"CKR_DEVICE_ERROR");

        assert_eq!(
            error,
            Error::TokenAbsence {
                place: "the card in 192.168.178.43".to_owned(),
                cause: "CKR_DEVICE_ERROR".to_owned(),
            }
        );
    }
}
