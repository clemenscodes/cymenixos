pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::partition_layer::PartitionLayer;
use crate::pool_name::PoolName;
use crate::role::Role;
use crate::role_table::RoleTable;
use parts::PoolParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Pool {
    name: PoolName,
    roles: Vec<Role>,
    tables: Vec<RoleTable>,
    partitions: Vec<PartitionLayer>,
}

impl Layer for Pool {
    type Layer = DomainLayer;
}

impl ValueObject for Pool {}

impl From<PoolParts> for Pool {
    fn from(parts: PoolParts) -> Self {
        let PoolParts {
            name,
            roles,
            tables,
            partitions,
        } = parts;
        Self {
            name,
            roles,
            tables,
            partitions,
        }
    }
}

impl Pool {
    #[must_use]
    pub fn name(&self) -> &PoolName {
        &self.name
    }

    #[must_use]
    pub fn roles(&self) -> &[Role] {
        &self.roles
    }

    #[must_use]
    pub fn tables(&self) -> &[RoleTable] {
        &self.tables
    }

    #[must_use]
    pub fn partitions(&self) -> &[PartitionLayer] {
        &self.partitions
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_pool_retains_its_name_and_the_roles_of_its_disks() {
        let parts = PoolParts {
            name: PoolName::from("system"),
            roles: vec![Role::from("target")],
            tables: Vec::new(),
            partitions: Vec::new(),
        };

        let pool = Pool::from(parts);

        assert_eq!(pool.name(), &PoolName::from("system"));
        assert_eq!(pool.roles(), &[Role::from("target")]);
    }
}
