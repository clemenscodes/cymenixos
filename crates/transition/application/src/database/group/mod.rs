pub mod parts;

use parts::DatabaseGroupParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DatabaseGroup {
    name: String,
    identifier: u32,
    member_names: Vec<String>,
}

impl From<DatabaseGroupParts> for DatabaseGroup {
    fn from(parts: DatabaseGroupParts) -> Self {
        let DatabaseGroupParts {
            name,
            identifier,
            member_names,
        } = parts;
        Self {
            name,
            identifier,
            member_names,
        }
    }
}

impl DatabaseGroup {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn identifier(&self) -> u32 {
        self.identifier
    }

    #[must_use]
    pub fn member_names(&self) -> &[String] {
        &self.member_names
    }
}
