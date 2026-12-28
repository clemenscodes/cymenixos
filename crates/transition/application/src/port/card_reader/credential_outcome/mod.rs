#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CredentialOutcome {
    Creation,
    PinRefusal,
}
