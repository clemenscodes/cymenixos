use serde::Deserialize;
use transition_application::storage::declaration::boot_code::disk_code::DiskCode;
use transition_application::storage::declaration::boot_code::disk_code::parts::DiskCodeParts;
use transition_application::storage::declaration::layer_name::LayerName;
use transition_application::storage::declaration::pool_name::PoolName;
use transition_application::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DiskCodeDocument {
    tool: String,
    pool: String,
    partition: Option<String>,
}

impl From<DiskCodeDocument> for DiskCode {
    fn from(document: DiskCodeDocument) -> Self {
        let DiskCodeDocument {
            tool,
            pool,
            partition,
        } = document;
        let parts = DiskCodeParts {
            tool: Tool::from(tool),
            pool: PoolName::from(pool),
            partition: partition.map(LayerName::from),
        };
        Self::from(parts)
    }
}
