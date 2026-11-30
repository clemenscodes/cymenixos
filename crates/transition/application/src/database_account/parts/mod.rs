use crate::account_kind::AccountKind;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DatabaseAccountParts {
    pub kind: AccountKind,
    pub name: String,
    pub identifier: u32,
    pub home: String,
    pub shell: String,
    pub password_hash: Option<String>,
}
