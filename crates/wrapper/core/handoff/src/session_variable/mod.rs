pub mod parts;

use alloc::string::String;

use parts::SessionVariableParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SessionVariable {
    name: String,
    value: String,
}

impl From<SessionVariableParts> for SessionVariable {
    fn from(parts: SessionVariableParts) -> Self {
        let SessionVariableParts { name, value } = parts;
        Self { name, value }
    }
}

impl SessionVariable {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn value(&self) -> &str {
        &self.value
    }
}
