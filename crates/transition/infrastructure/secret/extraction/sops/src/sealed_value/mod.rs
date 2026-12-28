pub mod sealed_text;

use aes_gcm::AesGcm;
use aes_gcm::KeyInit as _;
use aes_gcm::aead::Aead as _;
use aes_gcm::aead::Payload;
use aes_gcm::aead::consts::U32;
use aes_gcm::aead::generic_array::GenericArray;
use aes_gcm::aes::Aes256;
use base64::Engine as _;
use base64::prelude::BASE64_STANDARD;

use crate::error::Error;
use sealed_text::SealedText;

const PREFIX: &str = "ENC[AES256_GCM,";
const SUFFIX: &str = "]";
const NONCE_BYTES: usize = 32;

type SealedCipher = AesGcm<Aes256, U32>;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealedValue {
    data: Vec<u8>,
    nonce: Vec<u8>,
    tag: Vec<u8>,
}

fn value_error(path: &str, description: &impl ToString) -> Error {
    Error::Value {
        path: path.to_owned(),
        description: description.to_string(),
    }
}

fn try_decode_field(path: &str, field: &str, text: &str) -> Result<Vec<u8>, Error> {
    BASE64_STANDARD
        .decode(text)
        .map_err(|error| value_error(path, &format!("{field}: {error}")))
}

impl TryFrom<SealedText<'_>> for SealedValue {
    type Error = Error;

    fn try_from(sealed_text: SealedText<'_>) -> Result<Self, Self::Error> {
        let SealedText { path, text } = sealed_text;
        let Some(fields_text) = text
            .strip_prefix(PREFIX)
            .and_then(|rest| rest.strip_suffix(SUFFIX))
        else {
            return Err(value_error(path, &"no value ENC[AES256_GCM,...] of sops"));
        };
        let mut maybe_data = None;
        let mut maybe_nonce = None;
        let mut maybe_tag = None;
        for field in fields_text.split(',') {
            let Some((name, value)) = field.split_once(':') else {
                return Err(value_error(path, &format!("field {field} without a value")));
            };
            match name {
                "data" => maybe_data = Some(try_decode_field(path, name, value)?),
                "iv" => maybe_nonce = Some(try_decode_field(path, name, value)?),
                "tag" => maybe_tag = Some(try_decode_field(path, name, value)?),
                "type" => {}
                unknown => {
                    return Err(value_error(path, &format!("unknown field {unknown}")));
                }
            }
        }
        let Some(data) = maybe_data else {
            return Err(value_error(path, &"no field data"));
        };
        let Some(nonce) = maybe_nonce else {
            return Err(value_error(path, &"no field iv"));
        };
        let Some(tag) = maybe_tag else {
            return Err(value_error(path, &"no field tag"));
        };
        if nonce.len() != NONCE_BYTES {
            let length = nonce.len();
            return Err(value_error(path, &format!("iv of {length} bytes, not 32")));
        }
        Ok(Self { data, nonce, tag })
    }
}

impl SealedValue {
    pub fn try_open(
        &self,
        path: &str,
        key: &[u8],
        additional_data: &[u8],
    ) -> Result<Vec<u8>, Error> {
        let cipher =
            SealedCipher::new_from_slice(key).map_err(|error| value_error(path, &error))?;
        let nonce = GenericArray::from_slice(&self.nonce);
        let message = [self.data.as_slice(), self.tag.as_slice()].concat();
        let payload = Payload {
            msg: &message,
            aad: additional_data,
        };
        cipher.decrypt(nonce, payload).map_err(|_| Error::Opening {
            path: path.to_owned(),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_value_without_the_form_of_sops_is_refused() {
        let sealed_text = SealedText {
            path: "password:",
            text: "hunter2",
        };

        let value = SealedValue::try_from(sealed_text);

        assert_eq!(
            value,
            Err(Error::Value {
                path: "password:".to_owned(),
                description: "no value ENC[AES256_GCM,...] of sops".to_owned()
            })
        );
    }

    #[test]
    fn a_nonce_of_another_length_is_refused() {
        let sealed_text = SealedText {
            path: "password:",
            text: "ENC[AES256_GCM,data:AA==,iv:AAAA,tag:AAAAAAAAAAAAAAAAAAAAAA==,type:str]",
        };

        let value = SealedValue::try_from(sealed_text);

        assert_eq!(
            value,
            Err(Error::Value {
                path: "password:".to_owned(),
                description: "iv of 3 bytes, not 32".to_owned()
            })
        );
    }
}
