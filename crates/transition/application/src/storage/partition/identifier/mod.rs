use core::fmt;

use transition_core_storage_partition::identifier;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Identifier {
    identifier: identifier::Identifier,
}

impl From<&str> for Identifier {
    fn from(text: &str) -> Self {
        let identifier = identifier::Identifier::from(text);
        Self { identifier }
    }
}

impl From<String> for Identifier {
    fn from(text: String) -> Self {
        let identifier = identifier::Identifier::from(text);
        Self { identifier }
    }
}

impl fmt::Display for Identifier {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.identifier.fmt(formatter)
    }
}

impl From<Identifier> for identifier::Identifier {
    fn from(value: Identifier) -> Self {
        value.identifier
    }
}

impl From<identifier::Identifier> for Identifier {
    fn from(identifier: identifier::Identifier) -> Self {
        Self { identifier }
    }
}
