use crate::token_place::TokenPlace;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DecryptionReach {
    Race { program: String },
    Place { place: TokenPlace },
    Identity { identity_file: String },
}
