use crate::token_place::TokenPlace;

pub struct TokenSessionParts<'source, P> {
    pub module: &'source str,
    pub place: &'source TokenPlace,
    pub encrypted_file: &'source str,
    pub passphrase_source: &'source P,
}
