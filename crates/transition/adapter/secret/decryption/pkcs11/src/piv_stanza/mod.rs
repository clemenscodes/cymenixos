use age_core::format::FILE_KEY_BYTES;
use age_core::format::FileKey;
use age_core::format::Stanza;
use age_core::primitives::aead_decrypt;
use age_core::primitives::hkdf;
use base64::Engine as _;
use base64::prelude::BASE64_STANDARD_NO_PAD;
use p256::PublicKey;
use p256::elliptic_curve::sec1::ToEncodedPoint as _;

use crate::card_key::TAG_BYTES;
use crate::error::Error;

pub const STANZA_TAG: &str = "piv-p256";
const KEY_LABEL: &[u8] = b"piv-p256";
const EPHEMERAL_BYTES: usize = 33;
const WRAPPED_KEY_BYTES: usize = 32;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PivStanza {
    tag: [u8; TAG_BYTES],
    ephemeral_point: [u8; EPHEMERAL_BYTES],
    wrapped_key: [u8; WRAPPED_KEY_BYTES],
}

fn stanza_error(description: &impl ToString) -> Error {
    Error::Stanza {
        description: description.to_string(),
    }
}

fn try_decode_argument<const BYTES: usize>(argument: &str) -> Result<[u8; BYTES], Error> {
    let decoded = BASE64_STANDARD_NO_PAD
        .decode(argument)
        .map_err(|error| stanza_error(&error))?;
    let length = decoded.len();
    decoded
        .try_into()
        .map_err(|_| stanza_error(&format!("{length} bytes in {argument}, not {BYTES}")))
}

impl TryFrom<&Stanza> for PivStanza {
    type Error = Error;

    fn try_from(stanza: &Stanza) -> Result<Self, Self::Error> {
        if stanza.tag != STANZA_TAG {
            return Err(stanza_error(&format!("tag {}", stanza.tag)));
        }
        let [tag_argument, ephemeral_argument] = stanza.args.as_slice() else {
            let count = stanza.args.len();
            return Err(stanza_error(&format!("{count} arguments, not 2")));
        };
        let tag = try_decode_argument(tag_argument)?;
        let ephemeral_point = try_decode_argument(ephemeral_argument)?;
        let length = stanza.body.len();
        let wrapped_key = stanza
            .body
            .as_slice()
            .try_into()
            .map_err(|_| stanza_error(&format!("body of {length} bytes")))?;
        Ok(Self {
            tag,
            ephemeral_point,
            wrapped_key,
        })
    }
}

impl PivStanza {
    #[must_use]
    pub fn tag(&self) -> [u8; TAG_BYTES] {
        self.tag
    }

    pub fn try_expand_ephemeral_point(&self) -> Result<Vec<u8>, Error> {
        let public_key = PublicKey::from_sec1_bytes(&self.ephemeral_point)
            .map_err(|error| stanza_error(&error))?;
        let uncompressed = public_key.to_encoded_point(false);
        Ok(uncompressed.as_bytes().to_vec())
    }

    pub fn try_unwrap_file_key(
        &self,
        shared_secret: &[u8],
        recipient: &[u8],
        location: &str,
    ) -> Result<FileKey, Error> {
        let salt = [self.ephemeral_point.as_slice(), recipient].concat();
        let wrapping_key = hkdf(&salt, KEY_LABEL, shared_secret);
        let file_key =
            aead_decrypt(&wrapping_key, FILE_KEY_BYTES, &self.wrapped_key).map_err(|_| {
                Error::KeyUnwrapping {
                    location: location.to_owned(),
                }
            })?;
        Ok(FileKey::init_with_mut(|key| key.copy_from_slice(&file_key)))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn stanza_factory(arguments: &[&str], body: Vec<u8>) -> Stanza {
        Stanza {
            tag: STANZA_TAG.to_owned(),
            args: arguments.iter().copied().map(str::to_owned).collect(),
            body,
        }
    }

    #[test]
    fn a_stanza_names_its_tag_its_ephemeral_share_and_the_wrapped_file_key() {
        let stanza = stanza_factory(
            &["2LtlDw", "A7D44QMYxsgOe7/yfBv5wmHG+AwOaDBdKcxdJeQYh0MW"],
            vec![7; 32],
        );

        let piv_stanza = PivStanza::try_from(&stanza);

        assert_eq!(
            piv_stanza.map(|parsed| parsed.tag()),
            Ok([0xd8, 0xbb, 0x65, 0x0f])
        );
    }

    #[test]
    fn a_stanza_of_another_plugin_is_refused() {
        let stanza = Stanza {
            tag: "X25519".to_owned(),
            args: vec!["share".to_owned()],
            body: vec![7; 32],
        };

        let piv_stanza = PivStanza::try_from(&stanza);

        assert_eq!(
            piv_stanza,
            Err(Error::Stanza {
                description: "tag X25519".to_owned()
            })
        );
    }

    #[test]
    fn a_body_of_another_length_is_refused() {
        let stanza = stanza_factory(
            &["2LtlDw", "A7D44QMYxsgOe7/yfBv5wmHG+AwOaDBdKcxdJeQYh0MW"],
            vec![7; 16],
        );

        let piv_stanza = PivStanza::try_from(&stanza);

        assert_eq!(
            piv_stanza,
            Err(Error::Stanza {
                description: "body of 16 bytes".to_owned()
            })
        );
    }

    #[test]
    fn a_missing_ephemeral_share_is_refused() {
        let stanza = stanza_factory(&["2LtlDw"], vec![7; 32]);

        let piv_stanza = PivStanza::try_from(&stanza);

        assert_eq!(
            piv_stanza,
            Err(Error::Stanza {
                description: "1 arguments, not 2".to_owned()
            })
        );
    }

    #[test]
    fn the_ephemeral_share_expands_to_its_uncompressed_point() {
        let stanza = stanza_factory(
            &["2LtlDw", "A7D44QMYxsgOe7/yfBv5wmHG+AwOaDBdKcxdJeQYh0MW"],
            vec![7; 32],
        );

        let point = PivStanza::try_from(&stanza)
            .and_then(|parsed| parsed.try_expand_ephemeral_point())
            .map(|bytes| (bytes.len(), bytes.first().copied()));

        assert_eq!(point, Ok((65, Some(4))));
    }
}
