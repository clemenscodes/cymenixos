#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealingSecret {
    pub maybe_fingerprint: Option<String>,
    pub secret: String,
}
