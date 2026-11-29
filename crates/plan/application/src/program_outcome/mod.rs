#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ProgramOutcome {
    Success,
    Failure { status_text: String },
}
