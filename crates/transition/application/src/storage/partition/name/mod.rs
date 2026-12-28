use core::fmt;

use transition_core_storage_partition::name;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Name {
    name: name::Name,
}

impl From<&str> for Name {
    fn from(text: &str) -> Self {
        let name = name::Name::from(text);
        Self { name }
    }
}

impl From<String> for Name {
    fn from(text: String) -> Self {
        let name = name::Name::from(text);
        Self { name }
    }
}

impl Name {
    #[must_use]
    pub fn text(&self) -> &str {
        self.name.text()
    }
}

impl fmt::Display for Name {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.name.fmt(formatter)
    }
}

impl From<Name> for name::Name {
    fn from(value: Name) -> Self {
        value.name
    }
}

impl From<name::Name> for Name {
    fn from(name: name::Name) -> Self {
        Self { name }
    }
}
