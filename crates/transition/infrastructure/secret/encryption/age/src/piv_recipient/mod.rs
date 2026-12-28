use std::collections::HashSet;

use age::EncryptError;
use age::Recipient;
use age::secrecy::ExposeSecret as _;
use age_core::format::FileKey;
use age_core::format::Stanza;
use age_core::primitives::aead_encrypt;
use age_core::primitives::hkdf;
use base64::Engine as _;
use base64::prelude::BASE64_STANDARD_NO_PAD;
use p256::PublicKey;
use p256::ecdh::EphemeralSecret;
use p256::elliptic_curve::sec1::ToEncodedPoint as _;
use rand_core::OsRng;
use sha2::Digest as _;
use sha2::Sha256;

use crate::error::Error;
use crate::error::program_error;

pub const RECIPIENT_PREFIX: &str = "age1yubikey";
pub const STANZA_TAG: &str = "piv-p256";
const KEY_LABEL: &[u8] = b"piv-p256";
const TAG_BYTES: usize = 4;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct PivRecipient {
    text: String,
    public_key: PublicKey,
    point: Vec<u8>,
}

impl TryFrom<&str> for PivRecipient {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let (prefix, point) =
            bech32::decode(text).map_err(|error| program_error(&format!("{text}: {error}")))?;
        if prefix.as_str() != RECIPIENT_PREFIX {
            let description = format!("{text} is no recipient {RECIPIENT_PREFIX}");
            return Err(program_error(&description));
        }
        let public_key = PublicKey::from_sec1_bytes(&point)
            .map_err(|error| program_error(&format!("{text}: {error}")))?;
        let compressed_point = public_key.to_encoded_point(true).as_bytes().to_vec();
        Ok(Self {
            text: text.to_owned(),
            public_key,
            point: compressed_point,
        })
    }
}

impl PivRecipient {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }

    #[must_use]
    pub fn tag(&self) -> String {
        let digest = Sha256::digest(&self.point);
        let tag = digest.get(..TAG_BYTES).unwrap_or_default();
        BASE64_STANDARD_NO_PAD.encode(tag)
    }
}

impl Recipient for PivRecipient {
    fn wrap_file_key(
        &self,
        file_key: &FileKey,
    ) -> Result<(Vec<Stanza>, HashSet<String>), EncryptError> {
        let ephemeral_secret = EphemeralSecret::random(&mut OsRng);
        let ephemeral_point = ephemeral_secret
            .public_key()
            .to_encoded_point(true)
            .as_bytes()
            .to_vec();
        let shared_secret = ephemeral_secret.diffie_hellman(&self.public_key);
        let salt = [ephemeral_point.as_slice(), self.point.as_slice()].concat();
        let shared_bytes = shared_secret.raw_secret_bytes();
        let wrapping_key = hkdf(&salt, KEY_LABEL, shared_bytes);
        let body = aead_encrypt(&wrapping_key, file_key.expose_secret());
        let stanza = Stanza {
            tag: STANZA_TAG.to_owned(),
            args: vec![self.tag(), BASE64_STANDARD_NO_PAD.encode(&ephemeral_point)],
            body,
        };
        Ok((vec![stanza], HashSet::new()))
    }
}

#[cfg(test)]
pub mod tests {
    use age_core::format::FILE_KEY_BYTES;
    use age_core::primitives::aead_decrypt;
    use bech32::Bech32;
    use bech32::Hrp;
    use p256::SecretKey;
    use p256::ecdh::diffie_hellman;

    use super::*;

    pub const SECRET_SCALAR: [u8; 32] = [
        1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25,
        26, 27, 28, 29, 30, 31, 32,
    ];

    pub fn recipient_text(scalar: [u8; 32]) -> Result<String, String> {
        let secret_key = SecretKey::from_slice(&scalar).map_err(|error| error.to_string())?;
        let point = secret_key.public_key().to_encoded_point(true);
        let prefix = Hrp::parse(RECIPIENT_PREFIX).map_err(|error| error.to_string())?;
        bech32::encode::<Bech32>(prefix, point.as_bytes()).map_err(|error| error.to_string())
    }

    fn unwrapped_file_key(stanza: &Stanza, scalar: [u8; 32]) -> Result<Vec<u8>, String> {
        let secret_key = SecretKey::from_slice(&scalar).map_err(|error| error.to_string())?;
        let ephemeral_argument = stanza.args.get(1).ok_or("no ephemeral share")?;
        let ephemeral_point = BASE64_STANDARD_NO_PAD
            .decode(ephemeral_argument)
            .map_err(|error| error.to_string())?;
        let ephemeral_key =
            PublicKey::from_sec1_bytes(&ephemeral_point).map_err(|error| error.to_string())?;
        let scalar_value = secret_key.to_nonzero_scalar();
        let shared_secret = diffie_hellman(scalar_value, ephemeral_key.as_affine());
        let recipient_point = secret_key.public_key().to_encoded_point(true);
        let salt = [ephemeral_point.as_slice(), recipient_point.as_bytes()].concat();
        let shared_bytes = shared_secret.raw_secret_bytes();
        let wrapping_key = hkdf(&salt, KEY_LABEL, shared_bytes);
        aead_decrypt(&wrapping_key, FILE_KEY_BYTES, &stanza.body).map_err(|error| error.to_string())
    }

    fn recipient_tag(scalar: [u8; 32]) -> Result<String, String> {
        let text = recipient_text(scalar)?;
        let recipient = PivRecipient::try_from(text.as_str()).map_err(|error| error.to_string())?;
        Ok(recipient.tag())
    }

    fn wrapped_stanzas(scalar: [u8; 32], file_key: &FileKey) -> Result<Vec<Stanza>, String> {
        let text = recipient_text(scalar)?;
        let recipient = PivRecipient::try_from(text.as_str()).map_err(|error| error.to_string())?;
        let (stanzas, labels) = recipient
            .wrap_file_key(file_key)
            .map_err(|error| error.to_string())?;
        if !labels.is_empty() {
            return Err(format!("labels {labels:?}"));
        }
        Ok(stanzas)
    }

    #[test]
    fn a_recipient_of_the_plugin_names_the_tag_the_plugin_writes_for_its_point() {
        let scalar = SECRET_SCALAR;

        let tag = recipient_tag(scalar);

        assert_eq!(tag, Ok("0oTwYg".to_owned()));
    }

    #[test]
    fn a_recipient_of_x25519_is_no_recipient_of_the_plugin() {
        let text = "age1t7rxyev2z3rw82stdlrrepyc39nvn86l5078zqkf5uasdy86jp6svpy7pa";

        let recipient = PivRecipient::try_from(text);

        assert!(recipient.is_err());
    }

    #[test]
    fn the_key_of_the_card_unwraps_the_file_key_its_stanza_wraps() {
        let file_key = FileKey::init_with_mut(|key| key.copy_from_slice(&[7; FILE_KEY_BYTES]));

        let stanzas = wrapped_stanzas(SECRET_SCALAR, &file_key);

        let file_keys: Result<Vec<Vec<u8>>, String> = stanzas.and_then(|stanzas| {
            stanzas
                .iter()
                .map(|stanza| unwrapped_file_key(stanza, SECRET_SCALAR))
                .collect()
        });
        assert_eq!(file_keys, Ok(vec![vec![7; FILE_KEY_BYTES]]));
    }

    #[test]
    fn a_stanza_names_the_tag_of_its_card_and_an_ephemeral_share() {
        let file_key = FileKey::init_with_mut(|key| key.copy_from_slice(&[7; FILE_KEY_BYTES]));

        let stanzas = wrapped_stanzas(SECRET_SCALAR, &file_key);

        let shapes: Result<Vec<String>, String> = stanzas.map(|stanzas| {
            stanzas
                .iter()
                .map(|stanza| {
                    let tag = stanza.args.first();
                    let count = stanza.args.len();
                    format!("{} {tag:?} {count}", stanza.tag)
                })
                .collect()
        });
        assert_eq!(shapes, Ok(vec![format!("{STANZA_TAG} Some(\"0oTwYg\") 2")]));
    }
}
