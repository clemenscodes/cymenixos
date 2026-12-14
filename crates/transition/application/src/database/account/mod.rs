pub mod parts;

use crate::account_kind::AccountKind;
use parts::DatabaseAccountParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DatabaseAccount {
    kind: AccountKind,
    name: String,
    identifier: u32,
    home: String,
    shell: String,
    password_hash: Option<String>,
}

impl From<DatabaseAccountParts> for DatabaseAccount {
    fn from(parts: DatabaseAccountParts) -> Self {
        let DatabaseAccountParts {
            kind,
            name,
            identifier,
            home,
            shell,
            password_hash,
        } = parts;
        Self {
            kind,
            name,
            identifier,
            home,
            shell,
            password_hash,
        }
    }
}

impl DatabaseAccount {
    #[must_use]
    pub fn kind(&self) -> AccountKind {
        self.kind
    }

    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn identifier(&self) -> u32 {
        self.identifier
    }

    #[must_use]
    pub fn home(&self) -> &str {
        &self.home
    }

    #[must_use]
    pub fn shell(&self) -> &str {
        &self.shell
    }

    #[must_use]
    pub fn maybe_password_hash(&self) -> Option<&str> {
        self.password_hash.as_deref()
    }
}
