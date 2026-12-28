#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum SessionOutcome<S> {
    Session { session: S },
    Absence { cause: String },
}
