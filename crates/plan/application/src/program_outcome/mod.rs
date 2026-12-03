#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ProgramOutcome {
    Success,
    Error { status_text: String },
}
