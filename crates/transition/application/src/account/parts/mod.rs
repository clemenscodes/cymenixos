use crate::account::identifier_source::IdentifierSource;
use crate::account::password_source::PasswordSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AccountParts {
    pub name: String,
    pub home: String,
    pub shell: String,
    pub identifier_source: IdentifierSource,
    pub password_source: PasswordSource,
    pub group_names: Vec<String>,
}
