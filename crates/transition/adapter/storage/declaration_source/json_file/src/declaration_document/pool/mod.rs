mod partition_layer;
mod role_table;

use serde::Deserialize;
use transition_core_storage_declaration::partition_layer::PartitionLayer;
use transition_core_storage_declaration::pool::Pool;
use transition_core_storage_declaration::pool::parts::PoolParts;
use transition_core_storage_declaration::pool_name::PoolName;
use transition_core_storage_declaration::role::Role;
use transition_core_storage_declaration::role_table::RoleTable;

use crate::Error;
use partition_layer::PartitionLayerDocument;
use role_table::RoleTableDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PoolDocument {
    name: String,
    roles: Vec<String>,
    tables: Vec<RoleTableDocument>,
    partitions: Vec<PartitionLayerDocument>,
}

impl TryFrom<PoolDocument> for Pool {
    type Error = Error;

    fn try_from(document: PoolDocument) -> Result<Self, Self::Error> {
        let PoolDocument {
            name,
            roles: role_texts,
            tables: table_documents,
            partitions: partition_documents,
        } = document;
        let roles = role_texts.into_iter().map(Role::from).collect();
        let tables = table_documents
            .into_iter()
            .map(RoleTable::try_from)
            .collect::<Result<Vec<RoleTable>, Error>>()?;
        let partitions = partition_documents
            .into_iter()
            .map(PartitionLayer::from)
            .collect();
        let parts = PoolParts {
            name: PoolName::from(name),
            roles,
            tables,
            partitions,
        };
        Ok(Self::from(parts))
    }
}
