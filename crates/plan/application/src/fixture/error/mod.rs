use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct FixtureError {
    description: String,
}

impl From<&str> for FixtureError {
    fn from(description: &str) -> Self {
        let owned_description = description.to_owned();
        Self {
            description: owned_description,
        }
    }
}

impl fmt::Display for FixtureError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.description)
    }
}

impl core::error::Error for FixtureError {}
