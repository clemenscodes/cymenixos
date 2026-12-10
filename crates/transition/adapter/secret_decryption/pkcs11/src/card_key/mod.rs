pub mod parts;

use p256::PublicKey;
use p256::elliptic_curve::sec1::ToEncodedPoint as _;
use sha2::Digest as _;
use sha2::Sha256;

use crate::error::Error;
use parts::CardKeyParts;

pub const TAG_BYTES: usize = 4;
const UNCOMPRESSED_BYTES: usize = 65;
const OCTET_STRING_PREFIX: [u8; 2] = [0x04, 0x41];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardKey {
    token: usize,
    identifier: Vec<u8>,
    recipient: Vec<u8>,
}

fn point_error(description: &impl ToString) -> Error {
    Error::Point {
        description: description.to_string(),
    }
}

fn try_strip_octet_string(point: &[u8]) -> Result<&[u8], Error> {
    let wrapped_bytes = OCTET_STRING_PREFIX.len() + UNCOMPRESSED_BYTES;
    let stripped = match point.strip_prefix(&OCTET_STRING_PREFIX) {
        Some(inner) if point.len() == wrapped_bytes => inner,
        Some(_) | None => point,
    };
    if stripped.len() != UNCOMPRESSED_BYTES {
        let description = format!("{} bytes, not {UNCOMPRESSED_BYTES}", stripped.len());
        return Err(point_error(&description));
    }
    Ok(stripped)
}

impl TryFrom<CardKeyParts<'_>> for CardKey {
    type Error = Error;

    fn try_from(parts: CardKeyParts<'_>) -> Result<Self, Self::Error> {
        let CardKeyParts {
            token,
            identifier,
            point,
        } = parts;
        let uncompressed = try_strip_octet_string(point)?;
        let public_key =
            PublicKey::from_sec1_bytes(uncompressed).map_err(|error| point_error(&error))?;
        let recipient = public_key.to_encoded_point(true).as_bytes().to_vec();
        Ok(Self {
            token,
            identifier,
            recipient,
        })
    }
}

impl CardKey {
    #[must_use]
    pub fn token(&self) -> usize {
        self.token
    }

    #[must_use]
    pub fn identifier(&self) -> &[u8] {
        &self.identifier
    }

    #[must_use]
    pub fn recipient(&self) -> &[u8] {
        &self.recipient
    }

    #[must_use]
    pub fn tag(&self) -> [u8; TAG_BYTES] {
        let digest = Sha256::digest(&self.recipient);
        let mut tag = [0; TAG_BYTES];
        tag.copy_from_slice(&digest[..TAG_BYTES]);
        tag
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const UNCOMPRESSED_POINT: &str = "046b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296\
                                      4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5";
    const COMPRESSED_POINT: &str =
        "036b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296";

    fn bytes(text: &str) -> Vec<u8> {
        (0..text.len())
            .step_by(2)
            .filter_map(|position| text.get(position..position + 2))
            .filter_map(|digits| u8::from_str_radix(digits, 16).ok())
            .collect()
    }

    #[test]
    fn the_recipient_of_a_card_key_is_its_compressed_point() {
        let point = bytes(UNCOMPRESSED_POINT);
        let parts = CardKeyParts {
            token: 0,
            identifier: vec![5],
            point: &point,
        };

        let card_key = CardKey::try_from(parts);

        let expectation = bytes(COMPRESSED_POINT);
        assert_eq!(
            card_key.as_ref().map(CardKey::recipient),
            Ok(expectation.as_slice())
        );
    }

    #[test]
    fn a_point_wrapped_in_an_octet_string_is_the_same_key() {
        let point = [OCTET_STRING_PREFIX.to_vec(), bytes(UNCOMPRESSED_POINT)].concat();
        let parts = CardKeyParts {
            token: 0,
            identifier: vec![5],
            point: &point,
        };

        let card_key = CardKey::try_from(parts);

        let expectation = bytes(COMPRESSED_POINT);
        assert_eq!(
            card_key.as_ref().map(CardKey::recipient),
            Ok(expectation.as_slice())
        );
    }

    #[test]
    fn a_point_of_another_curve_is_no_card_key_of_age() {
        let point = vec![4; 97];
        let parts = CardKeyParts {
            token: 0,
            identifier: vec![5],
            point: &point,
        };

        let card_key = CardKey::try_from(parts);

        assert_eq!(
            card_key,
            Err(Error::Point {
                description: "97 bytes, not 65".to_owned()
            })
        );
    }

    #[test]
    fn the_tag_is_the_start_of_the_digest_of_the_recipient() {
        let point = bytes(UNCOMPRESSED_POINT);
        let parts = CardKeyParts {
            token: 0,
            identifier: vec![5],
            point: &point,
        };

        let card_key = CardKey::try_from(parts);

        let digest = Sha256::digest(bytes(COMPRESSED_POINT));
        assert_eq!(
            card_key.map(|key| key.tag().to_vec()),
            Ok(digest[..4].to_vec())
        );
    }
}
