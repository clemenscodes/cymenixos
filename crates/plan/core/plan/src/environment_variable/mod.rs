#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnvironmentVariable {
    name: String,
    value: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnvironmentVariableParts {
    pub name: String,
    pub value: String,
}

impl From<EnvironmentVariableParts> for EnvironmentVariable {
    fn from(parts: EnvironmentVariableParts) -> Self {
        let EnvironmentVariableParts { name, value } = parts;
        Self { name, value }
    }
}

impl EnvironmentVariable {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn value(&self) -> &str {
        &self.value
    }
}
