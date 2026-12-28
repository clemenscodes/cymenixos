#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum LocationAnswer {
    Secrets { secrets: Vec<String> },
    Failure { description: String },
}
