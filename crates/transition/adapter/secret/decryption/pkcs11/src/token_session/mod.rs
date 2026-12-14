pub mod parts;

use core::cell::RefCell;
use std::collections::BTreeMap;
use std::collections::btree_map::Entry;

use cryptoki::context::CInitializeArgs;
use cryptoki::context::CInitializeFlags;
use cryptoki::context::Function;
use cryptoki::context::Pkcs11;
use cryptoki::error::Error as TokenError;
use cryptoki::error::RvError;
use cryptoki::mechanism::Mechanism;
use cryptoki::mechanism::elliptic_curve::EcKdf;
use cryptoki::mechanism::elliptic_curve::Ecdh1DeriveParams;
use cryptoki::object::Attribute;
use cryptoki::object::AttributeType;
use cryptoki::object::KeyType;
use cryptoki::object::ObjectClass;
use cryptoki::object::ObjectHandle;
use cryptoki::session::Session;
use cryptoki::session::UserType;
use cryptoki::slot::Slot;
use cryptoki::types::AuthPin;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::source::passphrase::PassphraseSource;

use crate::card_key::CardKey;
use crate::card_key::TAG_BYTES;
use crate::card_key::parts::CardKeyParts;
use crate::error::Error;
use crate::key_agreement::KeyAgreement;
use crate::token_place::TokenPlace;
use parts::TokenSessionParts;

const UNCOMPRESSED_BYTES: usize = 65;
const WRAPPED_POINT_BYTES: usize = 67;
const TOUCH_RETRIES: u32 = 3;

pub struct TokenSession<'source, P: PassphraseSource> {
    context: Pkcs11,
    slots: Vec<Slot>,
    place: &'source TokenPlace,
    subject: &'source str,
    sessions: RefCell<BTreeMap<usize, Session>>,
    passphrase_source: &'source P,
}

const fn touch_absence(error: &TokenError) -> bool {
    matches!(
        error,
        TokenError::Pkcs11(RvError::FunctionFailed, Function::DeriveKey)
    )
}

fn token_error(place: &TokenPlace, description: &impl ToString) -> Error {
    Error::Token {
        place: place.to_string(),
        description: description.to_string(),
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
            .map_err(|error| token_error(place, &error))?;
        let slots = context
            .get_slots_with_token()
            .map_err(|error| token_error(place, &error))?;
        if slots.is_empty() {
            return Err(Error::TokenAbsence {
                place: place.to_string(),
            });
        }
        Ok(Self {
            context,
            slots,
            place,
            subject,
            sessions: RefCell::new(BTreeMap::new()),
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

    fn try_read_card_keys(&self, token: usize) -> Result<Vec<CardKey>, Error> {
        let session = self.try_open_session(token)?;
        let template = [
            Attribute::Class(ObjectClass::PUBLIC_KEY),
            Attribute::KeyType(KeyType::EC),
        ];
        let handles = session
            .find_objects(&template)
            .map_err(|error| token_error(self.place, &error))?;
        let mut card_keys = Vec::new();
        for handle in handles {
            let attribute_types = [AttributeType::Id, AttributeType::EcPoint];
            let attributes = session
                .get_attributes(handle, &attribute_types)
                .map_err(|error| token_error(self.place, &error))?;
            let mut identifier = Vec::new();
            let mut point = Vec::new();
            for attribute in attributes {
                if let Attribute::Id(bytes) = attribute {
                    identifier = bytes;
                } else if let Attribute::EcPoint(bytes) = attribute {
                    point = bytes;
                }
            }
            match point.len() {
                UNCOMPRESSED_BYTES | WRAPPED_POINT_BYTES => {}
                _ => continue,
            }
            let parts = CardKeyParts {
                token,
                identifier,
                point: &point,
            };
            card_keys.push(CardKey::try_from(parts)?);
        }
        Ok(card_keys)
    }

    pub fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Error> {
        let mut card_recipients = Vec::new();
        for (token, slot) in self.slots.iter().enumerate() {
            let token_information = self
                .context
                .get_token_info(*slot)
                .map_err(|error| token_error(self.place, &error))?;
            let serial = token_information.serial_number().trim().to_owned();
            for card_key in self.try_read_card_keys(token)? {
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

    fn try_log_in(&self, session: &Session) -> Result<(), Error> {
        let prompt = format!("PIN of the PIV of {} for {}", self.place, self.subject);
        let pin = self
            .passphrase_source
            .try_read_passphrase(&prompt)
            .map_err(|error| Error::Pin {
                place: self.place.to_string(),
                description: error.to_string(),
            })?;
        let authentication = AuthPin::from(pin);
        session
            .login(UserType::User, Some(&authentication))
            .map_err(|error| Error::Pin {
                place: self.place.to_string(),
                description: error.to_string(),
            })
    }

    fn try_find_private_key(
        &self,
        session: &Session,
        card_key: &CardKey,
    ) -> Result<ObjectHandle, Error> {
        let identifier = card_key.identifier().to_vec();
        let template = [
            Attribute::Class(ObjectClass::PRIVATE_KEY),
            Attribute::Id(identifier),
        ];
        let handles = session
            .find_objects(&template)
            .map_err(|error| token_error(self.place, &error))?;
        handles
            .first()
            .copied()
            .ok_or_else(|| token_error(self.place, &"no private key beside its public key"))
    }
}

impl<P: PassphraseSource> KeyAgreement for TokenSession<'_, P> {
    fn place(&self) -> String {
        self.place.to_string()
    }

    fn try_find_card_key(&self, tag: [u8; TAG_BYTES]) -> Result<Option<CardKey>, Error> {
        for token in 0..self.slots.len() {
            let card_keys = self.try_read_card_keys(token)?;
            if let Some(card_key) = card_keys.into_iter().find(|key| key.tag() == tag) {
                return Ok(Some(card_key));
            }
        }
        Ok(None)
    }

    fn try_agree(&self, card_key: &CardKey, ephemeral_point: &[u8]) -> Result<Vec<u8>, Error> {
        let token = card_key.token();
        let mut sessions = self.sessions.borrow_mut();
        let session = match sessions.entry(token) {
            Entry::Occupied(entry) => entry.into_mut(),
            Entry::Vacant(entry) => {
                let session = self.try_open_session(token)?;
                self.try_log_in(&session)?;
                entry.insert(session)
            }
        };
        let private_key = self.try_find_private_key(session, card_key)?;
        let parameters = Ecdh1DeriveParams::new(EcKdf::null(), ephemeral_point);
        let mechanism = Mechanism::Ecdh1Derive(parameters);
        let mut retry_count = 0;
        let secret = loop {
            eprintln!(
                "cymenixos: PIV of {}: touch for {}",
                self.place, self.subject
            );
            match session.derive_key(&mechanism, private_key, &[]) {
                Ok(secret) => break secret,
                Err(error) if touch_absence(&error) && retry_count < TOUCH_RETRIES => {
                    retry_count += 1;
                    eprintln!(
                        "cymenixos: PIV of {}: no touch in time, asks again, \
                         {retry_count} of {TOUCH_RETRIES}",
                        self.place
                    );
                }
                Err(error) => return Err(token_error(self.place, &error)),
            }
        };
        let attribute_types = [AttributeType::Value];
        let attributes = session
            .get_attributes(secret, &attribute_types)
            .map_err(|error| token_error(self.place, &error))?;
        for attribute in attributes {
            if let Attribute::Value(bytes) = attribute {
                return Ok(bytes);
            }
        }
        Err(token_error(self.place, &"derived secret without value"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_derivation_that_failed_after_the_prompt_for_the_touch_lacks_the_touch() {
        let error = TokenError::Pkcs11(RvError::FunctionFailed, Function::DeriveKey);

        let presence = touch_absence(&error);

        assert!(presence);
    }

    #[test]
    fn a_refused_pin_or_another_failed_function_is_no_absence_of_the_touch() {
        let errors = [
            TokenError::Pkcs11(RvError::PinIncorrect, Function::Login),
            TokenError::Pkcs11(RvError::FunctionFailed, Function::Login),
            TokenError::Pkcs11(RvError::DeviceRemoved, Function::DeriveKey),
        ];

        let presences: Vec<bool> = errors.iter().map(touch_absence).collect();

        assert_eq!(presences, vec![false, false, false]);
    }
}
