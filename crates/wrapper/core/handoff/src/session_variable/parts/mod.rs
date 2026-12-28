use alloc::string::String;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SessionVariableParts {
    pub name: String,
    pub value: String,
}
