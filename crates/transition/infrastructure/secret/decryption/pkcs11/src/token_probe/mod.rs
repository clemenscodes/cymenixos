use core::cell::RefCell;

use crate::card_key::CardKey;
use crate::card_key::TAG_BYTES;
use crate::error::Error;
use crate::key_agreement::KeyAgreement;

pub trait TokenKeySource {
    fn location(&self) -> String;

    fn token_count(&self) -> usize;

    fn try_read_keys(&self, token: usize) -> Result<Vec<CardKey>, Error>;
}

pub struct TokenProbe<'keys, K: TokenKeySource> {
    keys: &'keys K,
    tokens: RefCell<Vec<usize>>,
    slot_names: RefCell<Vec<String>>,
}

impl<'keys, K: TokenKeySource> From<&'keys K> for TokenProbe<'keys, K> {
    fn from(keys: &'keys K) -> Self {
        Self {
            keys,
            tokens: RefCell::new(Vec::new()),
            slot_names: RefCell::new(Vec::new()),
        }
    }
}

impl<K: TokenKeySource> TokenProbe<'_, K> {
    #[must_use]
    pub fn tokens(&self) -> Vec<usize> {
        self.tokens.borrow().clone()
    }

    #[must_use]
    pub fn slot_text(&self) -> String {
        self.slot_names.borrow().join(", ")
    }
}

impl<K: TokenKeySource> KeyAgreement for TokenProbe<'_, K> {
    fn location(&self) -> String {
        self.keys.location()
    }

    fn try_find_card_key(&self, tag: [u8; TAG_BYTES]) -> Result<Option<CardKey>, Error> {
        for token in 0..self.keys.token_count() {
            let card_keys = self.keys.try_read_keys(token)?;
            let maybe_match = card_keys.iter().find(|key| key.tag() == tag);
            let match_presence = maybe_match.is_some();
            if let Some(card_key) = maybe_match {
                let slot_name = card_key.slot_name();
                let mut slot_names = self.slot_names.borrow_mut();
                if !slot_names.contains(&slot_name) {
                    slot_names.push(slot_name);
                }
            }
            let mut tokens = self.tokens.borrow_mut();
            if match_presence && !tokens.contains(&token) {
                tokens.push(token);
            }
        }
        Ok(None)
    }

    fn try_agree(&self, _: &CardKey, _: &[u8]) -> Result<Vec<u8>, Error> {
        Err(Error::Token {
            location: self.keys.location(),
            description: "a probe derives nothing".to_owned(),
        })
    }
}

#[cfg(test)]
mod tests {
    use p256::SecretKey;
    use p256::elliptic_curve::sec1::ToEncodedPoint as _;

    use super::*;
    use crate::card_key::parts::CardKeyParts;

    struct CardKeysFixture {
        tokens: Vec<Vec<CardKey>>,
    }

    impl TokenKeySource for CardKeysFixture {
        fn location(&self) -> String {
            "the card here".to_owned()
        }

        fn token_count(&self) -> usize {
            self.tokens.len()
        }

        fn try_read_keys(&self, token: usize) -> Result<Vec<CardKey>, Error> {
            Ok(self.tokens.get(token).cloned().unwrap_or_default())
        }
    }

    fn card_key(token: usize, scalar_byte: u8) -> Result<CardKey, String> {
        let secret_key =
            SecretKey::from_slice(&[scalar_byte; 32]).map_err(|error| error.to_string())?;
        let point = secret_key.public_key().to_encoded_point(false);
        let parts = CardKeyParts {
            token,
            identifier: vec![0x82],
            point: point.as_bytes(),
        };
        CardKey::try_from(parts).map_err(|error| error.to_string())
    }

    fn probed_tokens(token_scalars: &[u8], file_scalars: &[u8]) -> Result<Vec<usize>, String> {
        let mut tokens = Vec::new();
        for (token, scalar_byte) in token_scalars.iter().enumerate() {
            tokens.push(vec![card_key(token, *scalar_byte)?]);
        }
        let fixture = CardKeysFixture { tokens };
        let probe = TokenProbe::from(&fixture);
        for file_scalar in file_scalars {
            let file_key = card_key(0, *file_scalar)?;
            probe
                .try_find_card_key(file_key.tag())
                .map_err(|error| error.to_string())?;
        }
        Ok(probe.tokens())
    }

    #[test]
    fn every_card_of_a_location_whose_key_seals_a_file_joins_its_race() {
        let token_scalars = [7, 9];

        let tokens = probed_tokens(&token_scalars, &[7, 9]);

        assert_eq!(tokens, Ok(vec![0, 1]));
    }

    #[test]
    fn a_card_without_the_key_of_a_file_stays_out_of_its_race() {
        let token_scalars = [7, 9];

        let tokens = probed_tokens(&token_scalars, &[9]);

        assert_eq!(tokens, Ok(vec![1]));
    }
}
