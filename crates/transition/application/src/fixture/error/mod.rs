use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct FixtureError {
    description: String,
}

impl From<String> for FixtureError {
    fn from(description: String) -> Self {
        Self { description }
    }
}

impl fmt::Display for FixtureError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.description)
    }
}

impl core::error::Error for FixtureError {}

pub fn absence_error(path: &str) -> FixtureError {
    let description = format!("{path} is absent");
    FixtureError::from(description)
}
