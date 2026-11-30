use std::ffi::OsString;

use crate::session_variable::SessionVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RestorationParts {
    pub session_variables: Vec<SessionVariable>,
    pub received_names: Vec<OsString>,
    pub dropped_names: Vec<String>,
}
