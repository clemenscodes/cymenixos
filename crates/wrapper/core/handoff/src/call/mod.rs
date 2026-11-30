pub mod parts;

use std::ffi::OsString;

use parts::CallParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Call {
    arguments: Vec<OsString>,
    variable_names: Vec<OsString>,
}

impl From<CallParts> for Call {
    fn from(parts: CallParts) -> Self {
        let CallParts {
            arguments,
            variable_names,
        } = parts;
        Self {
            arguments,
            variable_names,
        }
    }
}

impl Call {
    #[must_use]
    pub fn arguments(&self) -> &[OsString] {
        &self.arguments
    }

    #[must_use]
    pub fn variable_names(&self) -> &[OsString] {
        &self.variable_names
    }
}
