pub mod allocation;
pub mod identifier_source;
pub mod parts;
pub mod password_source;

use crate::account::identifier_source::IdentifierSource;
use crate::account::password_source::PasswordSource;
use parts::AccountParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Account {
    name: String,
    home: String,
    shell: String,
    identifier_source: IdentifierSource,
    password_source: PasswordSource,
    group_names: Vec<String>,
}

impl From<AccountParts> for Account {
    fn from(parts: AccountParts) -> Self {
        let AccountParts {
            name,
            home,
            shell,
            identifier_source,
            password_source,
            group_names,
        } = parts;
        Self {
            name,
            home,
            shell,
            identifier_source,
            password_source,
            group_names,
        }
    }
}

impl Account {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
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
    pub fn identifier_source(&self) -> IdentifierSource {
        self.identifier_source
    }

    #[must_use]
    pub fn password_source(&self) -> &PasswordSource {
        &self.password_source
    }

    #[must_use]
    pub fn group_names(&self) -> &[String] {
        &self.group_names
    }
}
