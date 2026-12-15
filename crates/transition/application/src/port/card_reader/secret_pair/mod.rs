#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SecretPair {
    pub secret: String,
    pub sealing_secret: String,
}
