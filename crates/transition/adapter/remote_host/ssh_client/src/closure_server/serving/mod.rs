use std::path::PathBuf;

pub(crate) struct ClosureServing {
    pub(crate) socket: PathBuf,
    pub(crate) closure: String,
}
