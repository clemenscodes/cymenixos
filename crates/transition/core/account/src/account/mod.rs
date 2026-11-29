use crate::identifier_source::IdentifierSource;
use crate::password_source::PasswordSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Account {
    name: String,
    home: String,
    shell: String,
    identifier_source: IdentifierSource,
    password_source: PasswordSource,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct AccountParts {
    pub name: String,
    pub home: String,
    pub shell: String,
    pub identifier_source: IdentifierSource,
    pub password_source: PasswordSource,
}

impl From<AccountParts> for Account {
    fn from(parts: AccountParts) -> Self {
        let AccountParts {
            name,
            home,
            shell,
            identifier_source,
            password_source,
        } = parts;
        Self {
            name,
            home,
            shell,
            identifier_source,
            password_source,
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
}
