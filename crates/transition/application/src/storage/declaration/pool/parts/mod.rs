use crate::storage::declaration::partition_layer::PartitionLayer;
use crate::storage::declaration::pool_name::PoolName;
use crate::storage::declaration::role::Role;
use crate::storage::declaration::role_table::RoleTable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PoolParts {
    pub name: PoolName,
    pub roles: Vec<Role>,
    pub tables: Vec<RoleTable>,
    pub partitions: Vec<PartitionLayer>,
}
