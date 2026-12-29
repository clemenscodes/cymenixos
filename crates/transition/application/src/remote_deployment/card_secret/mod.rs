#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardSecret {
    pub secret: String,
    pub maybe_sealing_secret: Option<String>,
}
