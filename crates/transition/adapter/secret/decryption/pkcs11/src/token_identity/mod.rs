use core::cell::RefCell;

use age::DecryptError;
use age::Identity;
use age_core::format::FileKey;
use age_core::format::Stanza;

use crate::error::Error;
use crate::key_agreement::KeyAgreement;
use crate::piv_stanza::PivStanza;
use crate::piv_stanza::STANZA_TAG;

pub struct TokenIdentity<'agreement, A: KeyAgreement> {
    agreement: &'agreement A,
    error: RefCell<Option<Error>>,
}

impl<'agreement, A: KeyAgreement> From<&'agreement A> for TokenIdentity<'agreement, A> {
    fn from(agreement: &'agreement A) -> Self {
        Self {
            agreement,
            error: RefCell::new(None),
        }
    }
}

impl<A: KeyAgreement> TokenIdentity<'_, A> {
    #[must_use]
    pub fn maybe_error(&self) -> Option<Error> {
        self.error.borrow().clone()
    }

    fn try_unwrap(&self, stanza: &Stanza) -> Result<Option<FileKey>, Error> {
        let piv_stanza = PivStanza::try_from(stanza)?;
        let tag = piv_stanza.tag();
        let Some(card_key) = self.agreement.try_find_card_key(tag)? else {
            return Ok(None);
        };
        let ephemeral_point = piv_stanza.try_expand_ephemeral_point()?;
        let shared_secret = self.agreement.try_agree(&card_key, &ephemeral_point)?;
        let location = self.agreement.location();
        let recipient = card_key.recipient();
        piv_stanza
            .try_unwrap_file_key(&shared_secret, recipient, &location)
            .map(Some)
    }
}

impl<A: KeyAgreement> Identity for TokenIdentity<'_, A> {
    fn unwrap_stanza(&self, stanza: &Stanza) -> Option<Result<FileKey, DecryptError>> {
        if stanza.tag != STANZA_TAG {
            return None;
        }
        match self.try_unwrap(stanza) {
            Ok(Some(file_key)) => Some(Ok(file_key)),
            Ok(None) => None,
            Err(error) => {
                self.error.replace(Some(error));
                Some(Err(DecryptError::KeyDecryptionFailed))
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use std::io::Read as _;

    use age::Decryptor;
    use age::armor::ArmoredReader;
    use p256::SecretKey;
    use p256::ecdh::diffie_hellman;
    use p256::elliptic_curve::sec1::ToEncodedPoint as _;

    use super::*;
    use crate::card_key::CardKey;
    use crate::card_key::TAG_BYTES;
    use crate::card_key::parts::CardKeyParts;

    const SECRET_SCALAR: [u8; 32] = [
        1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25,
        26, 27, 28, 29, 30, 31, 32,
    ];
    const PLAINTEXT: &str = "correct horse battery staple\n";
    const ENCRYPTED_FILE: &str = "-----BEGIN AGE ENCRYPTED FILE-----
YWdlLWVuY3J5cHRpb24ub3JnL3YxCi0+IHBpdi1wMjU2IDBvVHdZZyBBNWdheWJP
cWNiOGhNV1NlSFdxVUM4ZU5VT3JMSW1WZUFFZ1JWd2NickZ6bgp3aklUcUlHWUlV
L0hyMFVUYkxDcGRNLy93MExrVzMrdXlLS0paT1Mzc0tnCi0+IFNrd0h3LWdyZWFz
ZQpWQQotLS0gRUNhOFRjR3FoUGxoWldXeGtWbVBianBsdFdieFBWNUpqdkllWEdB
OEhxVQo0nR9FX21MKF7AA4+amgGgxa7YNtB6KW5Kx0I0dzPqzfDW6MrLnQDXinZY
lOUSkjDjktmc9Uu6YIJSMQ6f
-----END AGE ENCRYPTED FILE-----
";

    struct SoftwareAgreement {
        secret_key: SecretKey,
    }

    impl KeyAgreement for SoftwareAgreement {
        fn location(&self) -> String {
            "the software key".to_owned()
        }

        fn try_find_card_key(&self, tag: [u8; TAG_BYTES]) -> Result<Option<CardKey>, Error> {
            let point = self.secret_key.public_key().to_encoded_point(false);
            let parts = CardKeyParts {
                token: 0,
                identifier: vec![5],
                point: point.as_bytes(),
            };
            let card_key = CardKey::try_from(parts)?;
            if card_key.tag() != tag {
                return Ok(None);
            }
            Ok(Some(card_key))
        }

        fn try_agree(&self, _: &CardKey, ephemeral_point: &[u8]) -> Result<Vec<u8>, Error> {
            let public_key =
                p256::PublicKey::from_sec1_bytes(ephemeral_point).map_err(|error| {
                    Error::Point {
                        description: error.to_string(),
                    }
                })?;
            let scalar = self.secret_key.to_nonzero_scalar();
            let shared_secret = diffie_hellman(scalar, public_key.as_affine());
            Ok(shared_secret.raw_secret_bytes().to_vec())
        }
    }

    fn decryption(scalar: [u8; 32]) -> Result<String, String> {
        let secret_key = SecretKey::from_slice(&scalar).map_err(|error| error.to_string())?;
        let agreement = SoftwareAgreement { secret_key };
        let identity = TokenIdentity::from(&agreement);
        let reader = ArmoredReader::new(ENCRYPTED_FILE.as_bytes());
        let decryptor = Decryptor::new(reader).map_err(|error| error.to_string())?;
        let identities = core::iter::once(&identity as &dyn Identity);
        let mut stream = decryptor
            .decrypt(identities)
            .map_err(|error| format!("{error} {:?}", identity.maybe_error()))?;
        let mut plaintext = String::new();
        stream
            .read_to_string(&mut plaintext)
            .map_err(|error| error.to_string())?;
        Ok(plaintext)
    }

    #[test]
    fn the_key_of_the_card_decrypts_a_file_the_plugin_of_the_yubikey_encrypted() {
        let scalar = SECRET_SCALAR;

        let plaintext = decryption(scalar);

        assert_eq!(plaintext, Ok(PLAINTEXT.to_owned()));
    }

    #[test]
    fn a_card_without_the_key_of_the_file_decrypts_nothing() {
        let mut scalar = SECRET_SCALAR;
        scalar[31] = 33;

        let plaintext = decryption(scalar);

        assert!(plaintext.is_err());
    }
}
