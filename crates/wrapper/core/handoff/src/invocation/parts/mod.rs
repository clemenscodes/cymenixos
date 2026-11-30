use std::ffi::OsString;

use crate::session_variable::SessionVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct InvocationParts {
    pub program: String,
    pub arguments: Vec<OsString>,
    pub variables: Vec<SessionVariable>,
}
