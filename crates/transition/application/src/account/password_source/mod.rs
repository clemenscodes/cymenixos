#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PasswordSource {
    Lock,
    HashFile { path: String },
}
