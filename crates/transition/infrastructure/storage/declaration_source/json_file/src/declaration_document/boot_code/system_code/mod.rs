use serde::Deserialize;
use transition_application::storage::declaration::boot_code::system_code::SystemCode;
use transition_application::storage::declaration::boot_code::system_code::parts::SystemCodeParts;
use transition_application::storage::declaration::layer_name::LayerName;
use transition_application::storage::declaration::pool_name::PoolName;
use transition_application::storage::declaration::tree_path::TreePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SystemCodeDocument {
    tree: String,
    pool: String,
    partition: String,
}

impl From<SystemCodeDocument> for SystemCode {
    fn from(document: SystemCodeDocument) -> Self {
        let SystemCodeDocument {
            tree,
            pool,
            partition,
        } = document;
        let parts = SystemCodeParts {
            tree: TreePath::from(tree),
            pool: PoolName::from(pool),
            partition: LayerName::from(partition),
        };
        Self::from(parts)
    }
}
