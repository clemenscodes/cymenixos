#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RealizedAccount {
    name: String,
    identifier: u32,
    home: String,
    shell: String,
    password_hash: Option<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RealizedAccountParts {
    pub name: String,
    pub identifier: u32,
    pub home: String,
    pub shell: String,
    pub password_hash: Option<String>,
}

impl From<RealizedAccountParts> for RealizedAccount {
    fn from(parts: RealizedAccountParts) -> Self {
        let RealizedAccountParts {
            name,
            identifier,
            home,
            shell,
            password_hash,
        } = parts;
        Self {
            name,
            identifier,
            home,
            shell,
            password_hash,
        }
    }
}

impl RealizedAccount {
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
