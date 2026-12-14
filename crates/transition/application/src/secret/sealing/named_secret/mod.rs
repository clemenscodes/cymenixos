#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct NamedSecret {
    pub name: String,
    pub text: String,
}
