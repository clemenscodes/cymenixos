use crate::storage::declaration::tools::Tools;
use crate::storage::declaration::volume::Volume;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SubpoolParts {
    pub tools: Tools,
    pub volumes: Vec<Volume>,
}
