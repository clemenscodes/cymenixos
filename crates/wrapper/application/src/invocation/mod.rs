pub mod parts;

use std::ffi::OsString;

use crate::session_variable::SessionVariable;
use parts::InvocationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Invocation {
    program: String,
    arguments: Vec<OsString>,
    variables: Vec<SessionVariable>,
}

impl From<InvocationParts> for Invocation {
    fn from(parts: InvocationParts) -> Self {
        let InvocationParts {
            program,
            arguments,
            variables,
        } = parts;
        Self {
            program,
            arguments,
            variables,
        }
    }
}

impl Invocation {
    #[must_use]
    pub fn program(&self) -> &str {
        &self.program
    }

    #[must_use]
    pub fn arguments(&self) -> &[OsString] {
        &self.arguments
    }

    #[must_use]
    pub fn variables(&self) -> &[SessionVariable] {
        &self.variables
    }
}
