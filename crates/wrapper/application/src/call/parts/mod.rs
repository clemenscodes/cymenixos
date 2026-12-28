use std::ffi::OsString;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CallParts {
    pub arguments: Vec<OsString>,
    pub variable_names: Vec<OsString>,
}
