pub mod parts;

use core::cell::RefCell;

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
use cryptoki::slot::Slot;
use transition_application::port::secret::decryption::token_location::TokenLocation;

use crate::card_key::CardKey;
use crate::card_key::TAG_BYTES;
use crate::card_key::parts::CardKeyParts;
use crate::error::Error;
use crate::key_agreement::KeyAgreement;
use crate::touch_announcement::TouchAnnouncement;
use crate::touch_announcement::touch_line;
use parts::TokenAgreementParts;

const UNCOMPRESSED_BYTES: usize = 65;
const WRAPPED_POINT_BYTES: usize = 67;

pub struct TokenAgreement {
    context: Pkcs11,
    slot: Slot,
    token: usize,
    location: TokenLocation,
    touch_retries: u32,
    session: RefCell<Option<Session>>,
    announcement: TouchAnnouncement,
}

impl From<TokenAgreementParts> for TokenAgreement {
    fn from(parts: TokenAgreementParts) -> Self {
        let TokenAgreementParts {
            context,
            slot,
            token,
            location,
            subject,
            touch_retries,
        } = parts;
        let line = touch_line(&location, &subject);
        let announcement = TouchAnnouncement::from(line.as_str());
        Self {
            context,
            slot,
            token,
            location,
            touch_retries,
            session: RefCell::new(None),
            announcement,
        }
    }
}

#[must_use]
pub const fn touch_absence(error: &TokenError) -> bool {
    matches!(
        error,
        TokenError::Pkcs11(RvError::FunctionFailed, Function::DeriveKey)
    )
}

pub fn token_error(location: &TokenLocation, description: &impl ToString) -> Error {
    Error::Token {
        location: location.to_string(),
        description: description.to_string(),
    }
}

pub fn try_read_token_keys(
    session: &Session,
    token: usize,
    location: &TokenLocation,
) -> Result<Vec<CardKey>, Error> {
    let template = [
        Attribute::Class(ObjectClass::PUBLIC_KEY),
        Attribute::KeyType(KeyType::EC),
    ];
    let handles = session
        .find_objects(&template)
        .map_err(|error| token_error(location, &error))?;
    let mut card_keys = Vec::new();
    for handle in handles {
        let attribute_types = [AttributeType::Id, AttributeType::EcPoint];
        let attributes = session
            .get_attributes(handle, &attribute_types)
            .map_err(|error| token_error(location, &error))?;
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

fn try_find_private_key(
    session: &Session,
    card_key: &CardKey,
    location: &TokenLocation,
) -> Result<ObjectHandle, Error> {
    let identifier = card_key.identifier().to_vec();
    let template = [
        Attribute::Class(ObjectClass::PRIVATE_KEY),
        Attribute::Id(identifier),
    ];
    let handles = session
        .find_objects(&template)
        .map_err(|error| token_error(location, &error))?;
    handles
        .first()
        .copied()
        .ok_or_else(|| token_error(location, &"no private key beside its public key"))
}

impl TokenAgreement {
    fn try_with_session<T>(
        &self,
        action: impl FnOnce(&Session) -> Result<T, Error>,
    ) -> Result<T, Error> {
        let mut maybe_session = self.session.borrow_mut();
        if maybe_session.is_none() {
            let session = self
                .context
                .open_ro_session(self.slot)
                .map_err(|error| token_error(&self.location, &error))?;
            *maybe_session = Some(session);
        }
        match maybe_session.as_ref() {
            Some(session) => action(session),
            None => Err(token_error(&self.location, &"no session")),
        }
    }

    fn announce_touch(&self) {
        if let Some(touch_text) = self.announcement.maybe_line() {
            eprintln!("{touch_text}");
        }
    }
}

impl KeyAgreement for TokenAgreement {
    fn location(&self) -> String {
        self.location.to_string()
    }

    fn try_find_card_key(&self, tag: [u8; TAG_BYTES]) -> Result<Option<CardKey>, Error> {
        let card_keys = self
            .try_with_session(|session| try_read_token_keys(session, self.token, &self.location))?;
        Ok(card_keys.into_iter().find(|key| key.tag() == tag))
    }

    fn try_agree(&self, card_key: &CardKey, ephemeral_point: &[u8]) -> Result<Vec<u8>, Error> {
        self.try_with_session(|session| {
            let private_key = try_find_private_key(session, card_key, &self.location)?;
            let parameters = Ecdh1DeriveParams::new(EcKdf::null(), ephemeral_point);
            let mechanism = Mechanism::Ecdh1Derive(parameters);
            let mut retry_count = 0;
            self.announce_touch();
            let secret = loop {
                match session.derive_key(&mechanism, private_key, &[]) {
                    Ok(secret) => break secret,
                    Err(error) if touch_absence(&error) && retry_count < self.touch_retries => {
                        retry_count += 1;
                        eprintln!(
                            "cymenixos: PIV of {}: no touch in time, asks again, {retry_count} of \
                             {}",
                            self.location, self.touch_retries
                        );
                    }
                    Err(error) => return Err(token_error(&self.location, &error)),
                }
            };
            let attribute_types = [AttributeType::Value];
            let attributes = session
                .get_attributes(secret, &attribute_types)
                .map_err(|error| token_error(&self.location, &error))?;
            for attribute in attributes {
                if let Attribute::Value(bytes) = attribute {
                    return Ok(bytes);
                }
            }
            Err(token_error(&self.location, &"derived secret without value"))
        })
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
