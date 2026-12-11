#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum AssertionOutcome {
    Secrets { secrets: Vec<String> },
    CredentialAbsence,
    Refusal,
}
