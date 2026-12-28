use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DiskCodeParts {
    pub tool: Tool,
    pub pool: PoolName,
    pub partition: Option<LayerName>,
}
