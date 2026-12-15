#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EntryOwner {
    home: String,
    user_identifier: u32,
    group_identifier: u32,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EntryOwnerParts {
    pub home: String,
    pub user_identifier: u32,
    pub group_identifier: u32,
}

impl From<EntryOwnerParts> for EntryOwner {
    fn from(parts: EntryOwnerParts) -> Self {
        let EntryOwnerParts {
            home,
            user_identifier,
            group_identifier,
        } = parts;
        Self {
            home,
            user_identifier,
            group_identifier,
        }
    }
}

impl EntryOwner {
    #[must_use]
    pub fn home(&self) -> &str {
        &self.home
    }

    #[must_use]
    pub fn user_identifier(&self) -> u32 {
        self.user_identifier
    }

    #[must_use]
    pub fn group_identifier(&self) -> u32 {
        self.group_identifier
    }
}
