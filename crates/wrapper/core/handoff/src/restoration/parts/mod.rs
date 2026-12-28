use alloc::string::String;
use alloc::vec::Vec;

use crate::session_variable::SessionVariable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RestorationParts {
    pub session_variables: Vec<SessionVariable>,
    pub received_names: Vec<String>,
    pub dropped_names: Vec<String>,
}
