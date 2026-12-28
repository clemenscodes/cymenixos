use crate::port::secret::decryption::token_location::TokenLocation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DecryptionReach {
    Race,
    Location { location: TokenLocation },
    Identity { identity_file: String },
}
