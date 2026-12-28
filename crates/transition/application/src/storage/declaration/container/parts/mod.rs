use crate::storage::declaration::file_system::FileSystem;
use crate::storage::declaration::opening::Opening;
use crate::storage::declaration::subpool::Subpool;
use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ContainerParts {
    pub openings: Vec<Opening>,
    pub subpool: Option<Subpool>,
    pub file_system: Option<FileSystem>,
    pub shrinkage: Option<Tool>,
}
