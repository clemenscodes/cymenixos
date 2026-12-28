use crate::token_location::TokenLocation;

pub struct TokenSessionParts<'source, P> {
    pub module: &'source str,
    pub location: &'source TokenLocation,
    pub subject: &'source str,
    pub passphrase_source: &'source P,
}
