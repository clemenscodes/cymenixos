use crate::token_location::TokenLocation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DecryptionReach {
    Race { program: String },
    Location { location: TokenLocation },
    Identity { identity_file: String },
}
