use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::partition_layer::PartitionLayer;
use crate::pool_name::PoolName;
use crate::role::Role;
use crate::role_table::RoleTable;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PoolParts {
    pub name: PoolName,
    pub roles: Vec<Role>,
    pub tables: Vec<RoleTable>,
    pub partitions: Vec<PartitionLayer>,
}

impl Layer for PoolParts {
    type Layer = DomainLayer;
}

impl ValueObject for PoolParts {}
