use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardDevice {
    pub path: String,
    pub description: String,
}

impl fmt::Display for CardDevice {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "FIDO2 of {} at {}", self.description, self.path)
    }
}
