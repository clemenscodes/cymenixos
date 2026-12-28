use crate::card_key::CardKey;
use crate::card_key::TAG_BYTES;
use crate::error::Error;

pub trait KeyAgreement {
    fn location(&self) -> String;

    fn try_find_card_key(&self, tag: [u8; TAG_BYTES]) -> Result<Option<CardKey>, Error>;

    fn try_agree(&self, card_key: &CardKey, ephemeral_point: &[u8]) -> Result<Vec<u8>, Error>;
}
