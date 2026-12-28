use core::fmt;

use transition_core_storage_table::designation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Designation {
    designation: designation::Designation,
}

impl From<&str> for Designation {
    fn from(text: &str) -> Self {
        let designation = designation::Designation::from(text);
        Self { designation }
    }
}

impl Designation {
    #[must_use]
    pub fn text(&self) -> &str {
        self.designation.text()
    }
}

impl fmt::Display for Designation {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.designation.fmt(formatter)
    }
}

impl From<Designation> for designation::Designation {
    fn from(value: Designation) -> Self {
        value.designation
    }
}

impl From<designation::Designation> for Designation {
    fn from(designation: designation::Designation) -> Self {
        Self { designation }
    }
}
