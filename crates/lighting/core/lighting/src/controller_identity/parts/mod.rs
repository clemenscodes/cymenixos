use alloc::string::String;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ControllerIdentityParts {
    pub name: String,
    pub serial: Option<String>,
}
