use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::tree_path::TreePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SystemCodeParts {
    pub tree: TreePath,
    pub pool: PoolName,
    pub partition: LayerName,
}
