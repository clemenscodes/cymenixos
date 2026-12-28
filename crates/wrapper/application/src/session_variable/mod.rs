pub mod parts;

use wrapper_core_handoff::session_variable as restored;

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

impl From<SessionVariable> for restored::SessionVariable {
    fn from(variable: SessionVariable) -> Self {
        let SessionVariable { name, value } = variable;
        Self::from(restored::parts::SessionVariableParts { name, value })
    }
}

impl From<&restored::SessionVariable> for SessionVariable {
    fn from(variable: &restored::SessionVariable) -> Self {
        Self {
            name: variable.name().to_owned(),
            value: variable.value().to_owned(),
        }
    }
}
